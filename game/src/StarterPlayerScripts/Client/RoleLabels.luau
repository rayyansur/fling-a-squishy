--!strict
-- Role labels over your own factory line (critic: "the pipeline cannot be read at a glance"):
-- "1 HOPPER", "2 BELT", "3 UPGRADE", "4 SQUEEZE = $" float by each stage's hopper, belt, middle
-- upgrader and press, numbered in the order a squishy travels. Only near (they fade out with
-- distance) and only your own yards, so the overview stays clean.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Map = (require(ReplicatedStorage.Shared.Config) :: any).Map

local Theme = require(ReplicatedStorage.Shared.Theme)

local RoleLabels = {}

local player = Players.LocalPlayer

-- every live label: hidden up close (the hopper stands beside the slingshot) and while throwing.
-- Drawn in screen space, projected from the anchor each frame: a billboard got cut off by the
-- machine parts in front of it, and an always-on-top one doesn't show in Studio captures.
local signs: { [BasePart]: TextLabel } = {}
local NEAR = 28
local FAR = 130
local screen: ScreenGui

-- the HUD's corner boxes in this screen's pixels (labels slid out from behind the menu buttons
-- as clipped words, e.g. "OPPER": the critic read them as broken text)
local GuiService = game:GetService("GuiService")
local hudBoxes: { GuiObject } = {}
local function hudRects(): { { Vector2 } }
	if hudBoxes[1] and not hudBoxes[1]:IsDescendantOf(game) then
		hudBoxes = {} -- the HUD was rebuilt
	end
	if #hudBoxes == 0 then
		local pg = player:FindFirstChildOfClass("PlayerGui")
		local hud = pg and pg:FindFirstChild("Hud")
		for _, name in { "Menu", "Cash", "Goal" } do -- (and never under the goal pill: first-30s critic)
			local f = hud and hud:FindFirstChild(name, true)
			if f and f:IsA("GuiObject") then
				table.insert(hudBoxes, f)
			end
		end
	end
	local out = {}
	for _, f in hudBoxes do
		local g = f:FindFirstAncestorOfClass("ScreenGui")
		if f.Visible and g then
			local inset = if g.IgnoreGuiInset then Vector2.zero else GuiService:GetGuiInset()
			local a = f.AbsolutePosition + inset
			table.insert(out, { a, a + f.AbsoluteSize })
		end
	end
	return out
end

local function makeLabel(text: string, c: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "RoleLabel"
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.BackgroundTransparency = 1
	l.Font = Theme.Fonts.header
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Visible = false
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c:Lerp(Color3.new(1, 1, 1), 0.55)),
		ColorSequenceKeypoint.new(0.5, c),
		ColorSequenceKeypoint.new(1, c:Lerp(Color3.new(1, 1, 1), 0.3)),
	})
	g.Rotation = 90
	g.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = c:Lerp(Theme.Palette.ink, 0.75)
	s.Thickness = 3.5
	s.Parent = l
	l.Parent = screen
	return l
end

-- family prefix -> label and colour, in travel order
local ROLES = {
	{ prefix = "store", text = "1  HOPPER", color = Color3.fromHex("#FFE45C") },
	{ prefix = "belt", text = "2  BELT", color = Color3.fromHex("#FFE45C") },
	-- the upgraders were the one unnumbered step (critic, round 77: "a first-time player can't tell
	-- what the arches do"); labelled on the middle one, clear of the belt label
	{ prefix = "upg", text = "3  UPGRADE", color = Color3.fromHex("#FFE45C"), pick = 2, maxUp = 11 },
	{ prefix = "sqz", text = "4  SQUEEZE = $", color = Color3.fromHex("#FFE45C"), front = true },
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
				if ri == i and tier and c:IsA("Model") then
					local want = (ROLES[i] :: any).pick
					if want then
						-- a fixed member of the family (upg1..3 are three machines, not tiers)
						if tier == want or (best == nil) or (bestTier ~= want and tier > bestTier) then
							best, bestTier = c, tier
						end
					elseif tier > bestTier then
						best, bestTier = c, tier
					end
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
			local top = Vector3.new(cf.Position.X, base + math.min(size.Y + 2.5, (ROLES[i] :: any).maxUp or 22), cf.Position.Z)
			if (ROLES[i] :: any).front then
				-- a tall press hides a label over it (and an always-on-top one never shows in
				-- captures): stand it in front, on the walkway side, at head height
				local tcf = Map.plotCFrame(plotIndex) * Map.terraceLocal(k)
				local lp = tcf:PointToObjectSpace(cf.Position)
				local half = math.max(size.X, size.Z) / 2
				local z = math.max(Map.WalkwayZ - 3, lp.Z - half - 1.5)
				top = tcf:PointToWorldSpace(Vector3.new(lp.X, base - tcf.Position.Y + 3.5, z)) -- low, at the press foot: the "+$" pops float above it (they collided at head height)
			end
			if not a then
				local p = Instance.new("Part")
				p.Name = "RoleAnchor"
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
				p.Transparency = 1
				p.Size = Vector3.new(0.2, 0.2, 0.2)
				p.Parent = stage
				local label = makeLabel(ROLES[i].text, ROLES[i].color)
				signs[p] = label
				p.Destroying:Connect(function()
					signs[p] = nil
					label:Destroy()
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
	screen = Instance.new("ScreenGui")
	screen.Name = "RoleLabels"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true -- WorldToViewportPoint counts from the very top
	screen.DisplayOrder = -1 -- under the HUD and panels
	screen.Parent = player:WaitForChild("PlayerGui")
	RunService:BindToRenderStep("RoleLabels", Enum.RenderPriority.Camera.Value + 5, function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		-- a title card or buy cut has the screen (first-30s critic: "1 HOPPER" under the card text)
		-- and before your first slingshot: then only its pad talks (first-30s critic: the pad sign,
		-- "1 HOPPER" and "4 SQUEEZE = $" stacked over each other on landing)
		local i = player:GetAttribute("PlotIndex")
		local plots = workspace:FindFirstChild("Plots")
		local plot = plots and i and plots:FindFirstChild("Plot" .. tostring(i))
		local items = plot and plot:FindFirstChild("Items")
		local s1 = items and items:FindFirstChild("Stage1")
		local started = s1 == nil or s1:GetAttribute("Auto") == true
		screen.Enabled = started and not (player:GetAttribute("TitleCard") or player:GetAttribute("BuyCut"))
		local at = cam.CFrame.Position
		local rects = hudRects()
		-- nearest first; a label that would overlap one already drawn hides (seen down the line
		-- from the side, HOPPER / BELT / UPGRADE stacked into one smear)
		local order = {}
		for p, label in signs do
			table.insert(order, { p = p, label = label, d = (p.Position - at).Magnitude })
		end
		table.sort(order, function(a, b)
			return a.d < b.d
		end)
		local placed: { { Vector2 } } = {}
		for _, e in order do
			local p, label, d = e.p, e.label, e.d
			local v, onScreen = cam:WorldToViewportPoint(p.Position)
			local show = onScreen and d > NEAR and d < FAR
			if show then
				-- about a sign's size in the world, never a speck far off nor huge up close
				local h = math.clamp(1400 / d, 26, 46) -- one gold style, min 26 (critic R88: "small labels, inconsistent colours"); (critic, round 81: the bigger ones sat heavy on the machines)
				label.Size = UDim2.fromOffset(h * 7, h)
				label.Position = UDim2.fromOffset(v.X, v.Y)
				-- the words' own width (TextScaled centres them in a wider box), anchored bottom-centre
				local w = #label.Text * h * 0.62
				local lo, hi = Vector2.new(v.X - w / 2, v.Y - h), Vector2.new(v.X + w / 2, v.Y)
				for _, r in rects do
					if lo.X < r[2].X and hi.X > r[1].X and lo.Y < r[2].Y and hi.Y > r[1].Y then
						show = false
						break
					end
				end
				if show then
					for _, r in placed do
						if lo.X < r[2].X + 6 and hi.X > r[1].X - 6 and lo.Y < r[2].Y + 4 and hi.Y > r[1].Y - 4 then
							show = false
							break
						end
					end
				end
				if show then
					table.insert(placed, { lo, hi })
				end
			end
			label.Visible = show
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

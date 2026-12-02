--!strict
-- Floating hologram words (buy buttons, stage titles, locked gates): bright gradient text with a
-- dark outline over a part, sized in studs so it reads like a sign in the world, bobbing gently
-- with a soft flicker. Parts with a `Holo` attribute in the plots get one automatically
-- (HoloColor, HoloSize); a part inside a gate model hides it once the gate is Open.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Theme = require(ReplicatedStorage.Shared.Theme)

local Holo = {}

export type Sign = { gui: BillboardGui, title: TextLabel, sub: TextLabel?, effect: TextLabel?, offset: Vector3 }

local live: { Sign } = {}

local function lighten(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), t)
end

-- a hologram over `adornee`: `title` in `color`, an optional second line (`sub`, the price) and
-- an optional `effect` line between them (what a buy does, e.g. "x2 value")
function Holo.make(adornee: BasePart, title: string, color: Color3, scale: number?, withSub: boolean?, maxDistance: number?, effect: string?): Sign
	local k = scale or 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "Holo"
	gui.Adornee = adornee
	local hasEffect = effect ~= nil and effect ~= ""
	-- studs plus a few pixels, so a far sign never shrinks to an unreadable speck (critic: "~10px")
	gui.Size = UDim2.new(11 * k, 50, (if hasEffect then 5.8 elseif withSub then 4.4 else 2.6) * k, if withSub then 22 else 12)
	gui.LightInfluence = 0
	gui.MaxDistance = maxDistance or 140
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false

	local function line(text: string, y: number, h: number, c: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, h)
		l.Position = UDim2.fromScale(0, y)
		l.Font = Theme.Fonts.header
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, lighten(c, 0.55)),
			ColorSequenceKeypoint.new(0.5, c),
			ColorSequenceKeypoint.new(1, lighten(c, 0.3)),
		})
		g.Rotation = 90
		g.Parent = l
		local s = Instance.new("UIStroke")
		s.Color = c:Lerp(Theme.Palette.ink, 0.75)
		s.Thickness = 3.5
		s.Parent = l
		l.Parent = gui
		return l
	end
	local titleLabel, sub, effectLabel
	if hasEffect then
		titleLabel = line(title, 0, 0.42, color)
		effectLabel = line(effect :: string, 0.44, 0.24, Color3.fromHex("#FFFFFF"))
		sub = if withSub then line("", 0.7, 0.3, Theme.Palette.lime) else nil
	else
		titleLabel = line(title, 0, if withSub then 0.55 else 1, color)
		sub = if withSub then line("", 0.58, 0.42, Theme.Palette.lime) else nil
	end
	local player = game:GetService("Players").LocalPlayer
	gui.Parent = player:WaitForChild("PlayerGui")
	local sign: Sign = { gui = gui, title = titleLabel, sub = sub, effect = effectLabel, offset = Vector3.zero }
	table.insert(live, sign)
	adornee.AncestryChanged:Connect(function()
		if not adornee:IsDescendantOf(workspace) then
			gui:Destroy()
		end
	end)
	return sign
end

-- recolour a line's gradient
function Holo.tint(label: TextLabel, color: Color3)
	local g = label:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, lighten(color, 0.55)),
			ColorSequenceKeypoint.new(0.5, color),
			ColorSequenceKeypoint.new(1, lighten(color, 0.3)),
		})
	end
	local s = label:FindFirstChildOfClass("UIStroke")
	if s then
		s.Color = color:Lerp(Theme.Palette.ink, 0.75)
	end
end

local function gateOf(inst: Instance): Instance?
	local p = inst.Parent
	while p do
		if p:GetAttribute("GateFor") then
			return p
		end
		p = p.Parent
	end
	return nil
end

local function attach(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local text = part:GetAttribute("Holo")
	if type(text) ~= "string" then
		return
	end
	local hex = part:GetAttribute("HoloColor")
	local size = part:GetAttribute("HoloSize")
	local sign = Holo.make(part, text, Color3.fromHex(if type(hex) == "string" then hex else "#FFFFFF"), if type(size) == "number" then size else 1)
	local gate = gateOf(part)
	if gate then
		local function sync()
			sign.gui.Enabled = gate:GetAttribute("Open") ~= true
		end
		sync()
		gate:GetAttributeChangedSignal("Open"):Connect(sync)
	else
		-- world titles step aside while your own throw lands, so the catch banner reads on its own
		local me = game:GetService("Players").LocalPlayer
		-- your own yards are named by the screen banner as you walk in (the far hologram clipped
		-- at the screen edge; UI critic): only other players' yards keep theirs
		local plot = part:FindFirstAncestorWhichIsA("Model")
		while plot and plot.Parent ~= workspace:FindFirstChild("Plots") do
			plot = plot.Parent :: any
		end
		local function sync()
			local mine = plot ~= nil and plot.Name == "Plot" .. tostring(me:GetAttribute("PlotIndex"))
			sign.gui.Enabled = not mine and me:GetAttribute("Throwing") ~= true and me:GetAttribute("Charging") ~= true
		end
		sync()
		local c = me:GetAttributeChangedSignal("Throwing"):Connect(sync)
		local c2 = me:GetAttributeChangedSignal("Charging"):Connect(sync)
		local c3 = me:GetAttributeChangedSignal("PlotIndex"):Connect(sync)
		part.Destroying:Connect(function()
			c:Disconnect()
			c2:Disconnect()
			c3:Disconnect()
		end)
	end
end

function Holo.start()
	local plots = workspace:WaitForChild("Plots")
	for _, d in plots:GetDescendants() do
		attach(d)
	end
	plots.DescendantAdded:Connect(attach)
	-- gentle bob + flicker, all signs in one loop
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for j = #live, 1, -1 do
			local s = live[j]
			if not s.gui.Parent then
				table.remove(live, j)
				continue
			end
			s.gui.StudsOffset = s.offset + Vector3.new(0, 0.18 * math.sin(t * 2 + j), 0)
			local flicker = if (t * 7 + j * 3) % 11 < 0.25 then 0.35 else 0
			s.title.TextTransparency = flicker
		end
	end)
end

return Holo

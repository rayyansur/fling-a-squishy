--!strict
-- One look for every GUI (DESIGN "Art direction", "UI"): bright saturated fills with a lip,
-- ink outlines, white outlined text, FredokaOne everywhere.
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local Theme = {}

Theme.Palette = {
	coral = hex("#FF5C7A"),
	pink = hex("#FF4FA3"),
	sky = hex("#3EC5FF"),
	lime = hex("#7CF25A"),
	lemon = hex("#FFD23F"),
	grape = hex("#9B5CFF"),
	orange = hex("#FF8A3D"),
	cream = hex("#FFF1DA"),
	steel = hex("#5E6F94"),
	ink = hex("#2B1B4A"),
	white = hex("#FFFFFF"),
	money = hex("#7CF25A"),
	grey = hex("#B8C4D6"),
}

-- button kinds: face colour + lip colour
Theme.Buttons = {
	primary = { hex("#FF4FA3"), hex("#C2286F") },
	secondary = { hex("#3EC5FF"), hex("#1E8FC2") },
	success = { hex("#7CF25A"), hex("#4DB52E") },
	disabled = { hex("#D9D4E6"), hex("#AFA8C2") },
	grape = { hex("#9B5CFF"), hex("#6B32C9") },
	lemon = { hex("#FFD23F"), hex("#D9A400") },
	coral = { hex("#FF5C7A"), hex("#C93A55") },
}

Theme.Fonts = {
	header = Enum.Font.FredokaOne,
	number = Enum.Font.FredokaOne,
	body = Enum.Font.FredokaOne,
	small = Enum.Font.GothamBold,
}

Theme.Corner = { small = 10, medium = 16, large = 22 }
Theme.Stroke = 3

Theme.Panel = {
	bg = hex("#FFFFFF"),
	corner = 22,
	stroke = 4,
	padding = 18,
}

Theme.Rarity = {
	hex("#B8C4D6"),
	hex("#4CD964"),
	hex("#3EC5FF"),
	hex("#9B5CFF"),
	hex("#FF8A3D"),
	hex("#FF2E88"),
}

-- Kit.UI theme (kit modals, store, toasts) in the same colours
Theme.Kit = {
	font = Enum.Font.FredokaOne,
	bg = hex("#FFFFFF"),
	panel = hex("#FFF1DA"),
	text = hex("#2B1B4A"),
	subtext = hex("#6E5C8F"),
	accent = hex("#FF4FA3"),
	accentText = hex("#FFFFFF"),
	good = hex("#7CF25A"),
	bad = hex("#FF5A5A"),
	corner = 22,
	header = hex("#9B5CFF"), -- grape title bands on the Store and Settings
	headerText = hex("#FFFFFF"),
}

-- an outlined white text label (UIStroke in ink)
function Theme.label(parent: Instance, text: string, props: { [string]: any }?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Text = text
	t.Font = Theme.Fonts.header
	t.TextColor3 = Theme.Palette.white
	t.TextScaled = true
	t.TextWrapped = true
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Palette.ink
	stroke.Thickness = 2.5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = t
	if props then
		for k, v in props do
			(t :: any)[k] = v
		end
	end
	t.Parent = parent
	return t
end

-- a rounded, outlined frame
function Theme.box(parent: Instance, color: Color3, corner: number?, props: { [string]: any }?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, corner or Theme.Corner.medium)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = Theme.Palette.ink
	s.Thickness = Theme.Stroke
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	if props then
		for k, v in props do
			(f :: any)[k] = v
		end
	end
	f.Parent = parent
	return f
end

return Theme

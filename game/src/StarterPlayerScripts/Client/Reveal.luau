--!strict
-- Rare catch cards (DESIGN "Feel": rare catch). Throwers catch on their own; a Rare+ first find
-- or a top-tier catch slides a small card in at the right edge, one at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Net = require(ReplicatedStorage.Kit.Net)
local Sound = require(script.Parent.Sound)
local SquishyModel = require(script.Parent.SquishyModel)

local S = Config.Squishies
local P = Theme.Palette

local Reveal = {}
local player = Players.LocalPlayer
local gui: ScreenGui

------------------------------------------------------------------ rare cards
local cardQueue: { { string } } = {}
local cardBusy = false

local function showCard(sub: string, rarity: number, giant: boolean, new: boolean)
	local info = S.ById[sub]
	local r = S.Rarities[rarity]
	local color = Theme.Rarity[rarity]
	-- a small card that slides in from the right edge (never over the middle of the screen)
	local card = Theme.box(gui, P.white, 16, {
		Name = "RareCard",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 300, 0, 76),
		Size = UDim2.fromOffset(250, 96),
	})
	-- three quarters size: a quick side note, not a takeover
	local cs = Instance.new("UIScale")
	cs.Scale = 0.82
	cs.Parent = card
	local stroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color = color
	stroke.Thickness = 5
	-- tinted by its rarity (critic: a plain white card clashed with the candy HUD)
	card.BackgroundColor3 = color:Lerp(P.white, 0.72)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(P.white, color:Lerp(P.white, 0.45))
	grad.Rotation = 90
	grad.Parent = card
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(80, 80)
	vp.Position = UDim2.fromOffset(8, 8)
	vp.Parent = card
	local m = SquishyModel.new(sub, 2)
	m:PivotTo(CFrame.new())
	m.Parent = vp
	local vcam = Instance.new("Camera")
	vcam.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -2.5), Vector3.zero)
	vcam.Parent = vp
	vp.CurrentCamera = vcam
	-- the text rows sit centred beside the picture, with or without the NEW! row
	local rows = if new then 3 else 2
	local y0 = (96 - (rows * 24 + (rows - 1) * 3)) / 2
	local function row(j: number, text: string, color: Color3): TextLabel
		return Theme.label(card, text, {
			Size = UDim2.new(1, -100, 0, 24),
			Position = UDim2.fromOffset(92, y0 + (j - 1) * 27),
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	row(1, string.upper(r.name) .. (if giant then " GIANT" else ""), color)
	local name = row(2, info and info.name or sub, P.ink);
	(name:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = false
	if new then
		row(3, "NEW!", P.lime)
	end
	Sound.play(if rarity >= 3 then "rare" else "pop", 1, 2, 0.3, 0.6)
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -28, 0, 76) }):Play() -- inside the safe area (critic: it clipped the right edge)
	task.wait(if rarity >= Config.UI.RevealFrom then 2.0 else 1.1)
	TweenService:Create(card, TweenInfo.new(0.25), { Position = UDim2.new(1, 300, 0, 76) }):Play()
	task.wait(0.3)
	card:Destroy()
end

local function pumpCards()
	if cardBusy then
		return
	end
	cardBusy = true
	-- world cards (the slingshot's upgrade card sits top-right in the throw view) step aside while
	-- reveal cards slide in there (they overlapped)
	Players.LocalPlayer:SetAttribute("RareCard", true)
	task.spawn(function()
		while #cardQueue > 0 do
			local c = table.remove(cardQueue, 1) :: { string }
			-- one thing at a time: reveal cards wait for the catch banner and any title card
			local me = Players.LocalPlayer
			local waited = 0
			while (me:GetAttribute("TitleCard") or me:GetAttribute("EggOpen")) and waited < 8 do
				waited += task.wait(0.1)
			end
			showCard(c[1], tonumber(c[2]) or 1, c[3] == "1", c[4] == "1")
		end
		cardBusy = false
		Players.LocalPlayer:SetAttribute("RareCard", nil)
	end)
end

local function onCaught(packed: string)
	local list = {}
	for item in string.gmatch(packed, "[^;]+") do
		local sub, rarity, giant, new = string.match(item, "^([%w_]+):(%d+):(%d):(%d)$")
		if sub then
			table.insert(list, { sub :: string, rarity :: string, giant :: string, new :: string })
		end
	end
	for _, c in list do
		local rarity = tonumber(c[2]) or 1
		if rarity >= Config.UI.RareCardFrom or c[4] == "1" then
			-- only the top tiers and rare first finds get a card (a late game full of first-finds
			-- kept one on screen; common finds just light the Dex badge)
			if (c[4] == "1" and rarity >= 3) or rarity >= Config.UI.AutoCardFrom then
				table.insert(cardQueue, c)
			end
		end
	end
	while #cardQueue > 4 do
		table.remove(cardQueue, 1)
	end
	pumpCards()
end

function Reveal.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "RevealUI"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	Net.listen("Caught", onCaught)
end

return Reveal

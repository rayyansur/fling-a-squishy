--!strict
-- What each upgrader does to a squishy you can see (Rayyan, round 89: "each upgrader needs to
-- visually change the squishes, like the sugar one for gummies should add sugar particles").
-- Every stage's three upgraders (Config/Factory `upgraders`) has its own treatment; a squishy
-- that passes all three wears all three. Treatments:
--   tint  = the body shifts toward a colour      gloss = a shiny coat (reflectance)
--   coat  = specks stuck all over it (sesame, sugar, kinako, stardust), they ride along
--   steam / drip / sparkle / petals / bubbles / sparks / rainbow = a light trail of particles
local Coating = {}

type Fx = {
	tint: string?,
	amt: number?,
	gloss: number?,
	coat: string?,
	n: number?,
	trail: string?,
	color: string?,
}

-- [stage][tier]
local SPECS: { { Fx } } = {
	{ -- Dumpling Dell: Steam Bath, Sesame Sprinkler, Golden Glaze Arch
		{ trail = "steam", tint = "#FFFFFF", amt = 0.3 },
		{ coat = "#C9A46A", n = 18, tint = "#FFF1D6", amt = 0.15 },
		{ tint = "#FFC93F", amt = 0.35, gloss = 0.3, trail = "sparkle", color = "#FFD23F" },
	},
	{ -- Butter Bluffs: Churn Swirl, Honey Drizzle, Golden Toast Arch
		{ tint = "#FFF7DD", amt = 0.35, trail = "sparkle", color = "#FFFFFF" },
		{ tint = "#F2A93B", amt = 0.25, gloss = 0.25, trail = "drip", color = "#F2A93B" },
		{ tint = "#C98A4B", amt = 0.35, trail = "sparkle", color = "#FFD23F" },
	},
	{ -- Boba Bay: Tea Shower, Syrup Spinner, Pearl Polisher
		{ tint = "#B07A4A", amt = 0.2, trail = "drip", color = "#C79563" },
		{ tint = "#6B3A1F", amt = 0.25, gloss = 0.3, trail = "drip", color = "#7A4526" },
		{ gloss = 0.5, trail = "sparkle", color = "#FFFFFF" },
	},
	{ -- Mochi Mountain: Blossom Breeze, Kinako Duster, Lantern Gate
		{ trail = "petals", color = "#FFB7D5" },
		{ coat = "#D9B07A", n = 22, tint = "#E8C89A", amt = 0.2 },
		{ tint = "#FFD9A0", amt = 0.2, trail = "sparkle", color = "#FF8A3D" },
	},
	{ -- Gummy Gorge: Sugar Snow, Sour Spray, Gummy Gloss
		{ coat = "#FFFFFF", n = 28, trail = "sparkle", color = "#FFFFFF" },
		{ tint = "#B8FF5A", amt = 0.15, trail = "bubbles", color = "#7CF25A" },
		{ gloss = 0.55 },
	},
	{ -- Cloud Peaks: Rainbow Mist, Breeze Tunnel, Lightning Charger
		{ trail = "rainbow" },
		{ trail = "steam", tint = "#FFFFFF", amt = 0.25 },
		{ trail = "sparks", color = "#FFE45C" },
	},
	{ -- Crystal Caverns: Facet Polisher, Glow Bath, Prism Arch
		{ gloss = 0.6, trail = "sparkle", color = "#FFFFFF" },
		{ tint = "#E6D4FF", amt = 0.3, trail = "sparkle", color = "#B57CFF" },
		{ trail = "rainbow" },
	},
	{ -- Galaxy Summit: Stardust Shower, Orbit Ring, Nebula Gate
		{ coat = "#FFFFFF", n = 18 },
		{ trail = "sparkle", color = "#3EC5FF" },
		{ tint = "#FF4FA3", amt = 0.25, trail = "sparkle", color = "#9B5CFF" },
	},
}
Coating.SPECS = SPECS

local DOT = "rbxasset://textures/particles/forcefield_glow_main.dds" -- a soft round dot

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#FF5C7A")),
	ColorSequenceKeypoint.new(0.25, Color3.fromHex("#FFD23F")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("#7CF25A")),
	ColorSequenceKeypoint.new(0.75, Color3.fromHex("#3EC5FF")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("#9B5CFF")),
})

local function body(m: Model): BasePart?
	local b = m:FindFirstChild("Body")
	if b and b:IsA("BasePart") then
		return b
	end
	return m.PrimaryPart
end

local function emitter(parent: BasePart, kind: string, color: Color3?, d: number): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Coat_" .. kind
	pe.LightInfluence = 0.3
	pe.Color = if kind == "rainbow" then RAINBOW else ColorSequence.new(color or Color3.new(1, 1, 1))
	pe.Shape = Enum.ParticleEmitterShape.Sphere
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pe.Orientation = Enum.ParticleOrientation.FacingCamera
	local s = math.clamp(d * 0.16, 0.18, 1.2)
	if kind == "steam" then
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Rate, pe.Lifetime = 5, NumberRange.new(0.6, 1)
		pe.Speed = NumberRange.new(d * 0.8, d * 1.2)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 1.5), NumberSequenceKeypoint.new(1, s * 3.5) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	elseif kind == "drip" then
		pe.Texture = DOT
		pe.Rate, pe.Lifetime = 3, NumberRange.new(0.4, 0.6)
		pe.Speed = NumberRange.new(0.5, 1)
		pe.Acceleration = Vector3.new(0, -d * 6, 0)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.8), NumberSequenceKeypoint.new(1, s * 0.4) })
		pe.Transparency = NumberSequence.new(0.1)
	elseif kind == "petals" then
		pe.Texture = DOT
		pe.Rate, pe.Lifetime = 3, NumberRange.new(1, 1.4)
		pe.Speed = NumberRange.new(0.6, 1.2)
		pe.Acceleration = Vector3.new(0, -1.2, 0)
		pe.Rotation, pe.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-120, 120)
		pe.Size = NumberSequence.new(s * 0.9)
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1) })
	elseif kind == "bubbles" then
		pe.Texture = DOT
		pe.Rate, pe.Lifetime = 4, NumberRange.new(0.5, 0.8)
		pe.Speed = NumberRange.new(d * 0.5, d)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.5), NumberSequenceKeypoint.new(1, s) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	elseif kind == "sparks" then
		pe.Texture = "rbxasset://textures/particles/fire_sparks_main.dds"
		pe.LightEmission = 1
		pe.LightInfluence = 0
		pe.Rate, pe.Lifetime = 6, NumberRange.new(0.15, 0.3)
		pe.Speed = NumberRange.new(d * 1.5, d * 2.5)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s * 0.6), NumberSequenceKeypoint.new(1, 0) })
	else -- sparkle, rainbow
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.LightEmission = 0.8
		pe.LightInfluence = 0
		pe.Rate, pe.Lifetime = 4, NumberRange.new(0.4, 0.7)
		pe.Speed = NumberRange.new(0.2, 0.6)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, 0) })
	end
	pe.Parent = parent
	return pe
end

-- specks stuck to the surface: emitted once, locked to the body, they ride along until it's
-- squished
local function coat(parent: BasePart, color: Color3, n: number, d: number)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Coat_specks"
	pe.Texture = DOT
	pe.Color = ColorSequence.new(color)
	pe.LightInfluence = 0.6
	pe.Shape = Enum.ParticleEmitterShape.Sphere
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	pe.Rate = 0
	pe.Speed = NumberRange.new(0)
	pe.LockedToPart = true
	pe.Lifetime = NumberRange.new(60)
	pe.Rotation = NumberRange.new(0, 360)
	pe.Size = NumberSequence.new(math.clamp(d * 0.1, 0.12, 0.6))
	pe.Parent = parent
	pe:Emit(n)
end

-- give a belt squishy upgrader `tier`'s treatment for stage `k`; d = its drawn size
function Coating.apply(m: Model, k: number, tier: number, d: number)
	local spec = SPECS[k] and SPECS[k][tier]
	local b = body(m)
	if not spec or not b then
		return
	end
	if spec.tint then
		local c = Color3.fromHex(spec.tint)
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and (p.Name == "Body" or p.Name == "Head" or p.Name == "Puff" or p.Name == "Ear") then
				p.Color = p.Color:Lerp(c, spec.amt or 0.3)
			end
		end
	end
	if spec.gloss then
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") and p.Name == "Body" then
				p.Reflectance = math.max(p.Reflectance, spec.gloss)
				if p.Material == Enum.Material.Plastic then
					p.Material = Enum.Material.SmoothPlastic
				end
			end
		end
	end
	if spec.coat then
		coat(b, Color3.fromHex(spec.coat), spec.n or 16, d)
	end
	if spec.trail then
		emitter(b, spec.trail, if spec.color then Color3.fromHex(spec.color) else nil, d)
	end
end

return Coating

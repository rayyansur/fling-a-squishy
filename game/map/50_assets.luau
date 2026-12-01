--!nocheck
-- Model templates the client clones (ReplicatedStorage.Assets): one smooth Blender squishy per
-- type (art/models/sq_<type>.py), pivoted at its base centre, about 2 studs wide. Client/
-- SquishyModel recolours "Body" and "Accent" per subtype and scales it to the type's size. Until
-- CI has uploaded a model, its template is a placeholder and the client draws the part-built
-- squishy instead.
local Shared = require("./lib/Shared")
local Config = Shared("Config")
local S = Config.Squishies

return function(B, ctx)
	local rs = ctx.game:GetService("ReplicatedStorage")
	local assets = B.folder(rs, "Assets")
	local sq = B.folder(assets, "Squishies")
	for _, t in S.Types do
		local m = ctx.Assets:place(sq, "sq_" .. t.id, B.CF.new(), { collide = false })
		m.Name = t.id
	end
	for _, d in assets:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			d.Anchored = true
		end
	end
end

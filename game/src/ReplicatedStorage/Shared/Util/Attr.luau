--!strict
-- Typed attribute reads (GetAttribute returns unknown).
local Attr = {}

function Attr.num(inst: Instance, name: string, default: number?): number
	local v = inst:GetAttribute(name)
	return if type(v) == "number" then v else (default or 0)
end

function Attr.str(inst: Instance, name: string, default: string?): string
	local v = inst:GetAttribute(name)
	return if type(v) == "string" then v else (default or "")
end

return Attr

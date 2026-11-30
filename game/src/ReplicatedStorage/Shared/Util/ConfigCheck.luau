--!strict
-- Config validation, run by the map build and at server boot: every item's `after` exists, the
-- price ramp only goes up, odds add to 100, every stage has its squishy type.
local ConfigCheck = {}

function ConfigCheck.run(Config: any): { string }
	local problems = {}
	local F, S, M = Config.Factory, Config.Squishies, Config.Map
	local keys = {}
	for _, it in F.Items do
		keys[it.key] = it
	end
	local lastP = -1
	for _, it in F.Items do
		for _, a in it.after do
			if a ~= "" and not keys[a] then
				table.insert(problems, it.key .. ": unknown 'after' " .. a)
			end
		end
		if it.p < lastP then
			table.insert(problems, it.key .. ": price ramp goes down")
		end
		lastP = it.p
		if not M.Buttons[it.key] then
			table.insert(problems, it.key .. ": no button spot in Config.Map.Buttons")
		end
	end
	if #F.Stages ~= M.TerraceCount or #S.Types ~= #F.Stages then
		table.insert(problems, "stages, terraces and squishy types must match")
	end
	for k, st in F.Stages do
		if S.Types[k].id ~= st.id then
			table.insert(problems, "stage " .. k .. " type mismatch: " .. st.id)
		end
		if #st.squeezers ~= #F.SqueezeRate or #st.upgraders ~= #F.UpgraderMult then
			table.insert(problems, st.name .. ": machine names don't match the tiers")
		end
	end
	local total = 0
	for _, r in S.Rarities do
		total += r.weight
	end
	if math.abs(total - 100) > 1e-6 then
		table.insert(problems, "rarity weights sum to " .. total)
	end
	for _, t in S.Types do
		if #t.subs ~= #S.Rarities then
			table.insert(problems, t.id .. ": needs one subtype per rarity")
		end
	end
	return problems
end

return ConfigCheck

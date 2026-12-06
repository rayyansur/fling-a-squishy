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
	-- each line's upgraders stand on flat straight runs, clear of the turns and the squeezer, and no
	-- button lands on a belt (the cloud lines test checks the same; here it fails the build early)
	local M = Config.Map
	local KEYS = { "belt2", "belt3", "upg1", "upg2", "upg3", "sqz2", "sqz3", "sqz4", "sqz5", "building", "in1", "in2", "in3", "out1", "out2", "out3", "out4" }
	for k = 1, M.TerraceCount do
		local l = M.line(k)
		for tier = 1, 3 do
			local d = M.Lines[k].upg[tier]
			local ok = false
			for _, r in l.runs do
				if d >= r.s0 + l.width / 2 + 2 and d <= r.s0 + r.len - l.width / 2 - 2 and r.ay == r.by then
					ok = true
				end
			end
			if not (ok and d < l.beltEnd - 2) then
				table.insert(problems, ("stage %d upgrader %d at %.1f is off a flat straight run"):format(k, tier, d))
			end
		end
		for _, key in KEYS do
			local spot = M.buttonSpot(k, key)
			if M.lineDist(k, spot[1], spot[2]) < l.width / 2 + 3.5 then
				table.insert(problems, ("stage %d button %s sits on the belt"):format(k, key))
			end
		end
	end
	return problems
end

return ConfigCheck

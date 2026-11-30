--!nocheck
-- Build-time config validation: the same checks the server runs at boot.
local Shared = require("./lib/Shared")

return function(B, ctx)
	local Config = Shared("Config")
	local ConfigCheck = Shared("Util/ConfigCheck")
	local problems = ConfigCheck.run(Config)
	if #problems > 0 then
		error("Config validation failed:\n  " .. table.concat(problems, "\n  "))
	end
	print(("config valid: %d stages, %d items per stage, %d parts so far"):format(#Config.Factory.Stages, #Config.Factory.Items, B.partCount))
end

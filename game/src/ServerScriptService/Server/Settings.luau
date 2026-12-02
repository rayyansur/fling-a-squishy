--!strict
-- Settings: music and sound-effect volume (0..1) and offer cards, saved and mirrored to
-- attributes the client reads: SetMusicVol / SetSfxVol / SetOffers (SetMusic / SetSfx stay as
-- "is it on" for older readers).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Net = require(ReplicatedStorage.Kit.Net)
local Data = require(ServerScriptService.Kit.Data)

local Settings = {}

local function mirror(player: Player)
	local d = Data.get(player)
	if not d then
		return
	end
	local s = d.settings
	player:SetAttribute("SetMusicVol", s.musicVol)
	player:SetAttribute("SetSfxVol", s.sfxVol)
	player:SetAttribute("SetMusic", s.musicVol > 0)
	player:SetAttribute("SetSfx", s.sfxVol > 0)
	player:SetAttribute("SetOffers", s.offers)
end

local function vol(v: number): number
	return math.clamp(math.round(v * 20) / 20, 0, 1)
end

function Settings.start()
	Net.on("SettingsSave", { args = { "boolean", "number", "number" }, rate = 6 }, function(player, offers, musicVol, sfxVol)
		Data.update(player, function(d)
			d.settings.offers = offers
			d.settings.musicVol = vol(musicVol)
			d.settings.sfxVol = vol(sfxVol)
		end)
		mirror(player)
	end)
	Data.onLoaded(function(player)
		-- saves from before the sliders: an "off" switch becomes volume 0
		Data.update(player, function(d)
			local s = d.settings
			s.musicVol = if type(s.musicVol) == "number" then s.musicVol else 1
			s.sfxVol = if type(s.sfxVol) == "number" then s.sfxVol else 1
			if s.music == false then
				s.musicVol, s.music = 0, true
			end
			if s.sfx == false then
				s.sfxVol, s.sfx = 0, true
			end
		end)
		mirror(player)
	end)
end

return Settings

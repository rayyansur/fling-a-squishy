--!strict
-- Music + SFX. Ids come from Config.Audio; 0 = silent. 2D one-shots, 3D sounds at a point (the
-- squeezer squelch, squishy squeaks) and a music loop. Settings mute the groups.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local A = Config.Audio
local Sound = {}

local music = Instance.new("SoundGroup")
music.Name = "Music"
music.Volume = A.MusicVolume
music.Parent = SoundService
local sfx = Instance.new("SoundGroup")
sfx.Name = "SFX"
sfx.Volume = A.SfxVolume
sfx.Parent = SoundService

local cache: { [string]: Sound } = {}
local recent: { [string]: { number } } = {}

local function make(slot: string, id: number, group: SoundGroup): Sound?
	if id == 0 then
		return nil
	end
	local cached = cache[slot]
	if cached then
		return cached
	end
	local s = Instance.new("Sound")
	s.Name = slot
	s.SoundId = "rbxassetid://" .. id
	s.SoundGroup = group
	s.Parent = SoundService
	cache[slot] = s
	return s
end

local function allowed(slot: string, limit: number?, window: number?): boolean
	if not limit then
		return true
	end
	local now = os.clock()
	local keep: { number } = {}
	for _, t in (recent[slot] or {}) :: { number } do
		if now - t < (window or 0.2) then
			table.insert(keep, t)
		end
	end
	if #keep >= limit then
		recent[slot] = keep
		return false
	end
	table.insert(keep, now)
	recent[slot] = keep
	return true
end

-- a 2D one-shot; limit = max plays per `window` seconds
function Sound.play(slot: string, pitch: number?, limit: number?, window: number?, volume: number?)
	local s = make(slot, A.Sfx[slot] or 0, sfx)
	if not s or not allowed(slot, limit, window) then
		return
	end
	local c = s:Clone()
	c.PlaybackSpeed = pitch or 1
	c.Volume = volume or 0.5
	c.Parent = SoundService
	c:Play()
	c.Ended:Once(function()
		c:Destroy()
	end)
end

-- a 3D one-shot at a world position (rolloff in studs)
function Sound.at(slot: string, pos: Vector3, pitch: number?, rolloff: { number }?, volume: number?)
	local id = A.Sfx[slot] or 0
	if id == 0 then
		return
	end
	local cam = workspace.CurrentCamera
	local ro = rolloff or { 10, 60 }
	if cam and (cam.CFrame.Position - pos).Magnitude > ro[2] + 10 then
		return
	end
	local att = Instance.new("Attachment")
	att.WorldCFrame = CFrame.new(pos)
	att.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.SoundGroup = sfx
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = ro[1]
	s.RollOffMaxDistance = ro[2]
	s.PlaybackSpeed = pitch or 1
	s.Volume = volume or 0.6
	s.Parent = att
	s:Play()
	s.Ended:Once(function()
		att:Destroy()
	end)
	task.delay(6, function()
		if att.Parent then
			att:Destroy()
		end
	end)
end

local current: Sound? = nil
function Sound.music(slot: string)
	local s = make("music_" .. slot, A.Music[slot] or 0, music)
	if s == current then
		return
	end
	local old = current
	current = s
	if old then
		local t = TweenService:Create(old, TweenInfo.new(A.Crossfade), { Volume = 0 })
		t.Completed:Once(function()
			old:Stop()
		end)
		t:Play()
	end
	if s then
		s.Looped = true
		s.Volume = 0
		s:Play()
		TweenService:Create(s, TweenInfo.new(A.Crossfade), { Volume = 1 }):Play()
	end
end

function Sound.sting(slot: string)
	local s = make("music_" .. slot, A.Music[slot] or 0, music)
	if s then
		s.Looped = false
		s.Volume = 1
		s:Play()
	end
end

function Sound.start()
	local player = Players.LocalPlayer
	local function vol(name: string): number
		local v = player:GetAttribute(name)
		return if type(v) == "number" then math.clamp(v, 0, 1) else 1
	end
	local function apply()
		music.Volume = A.MusicVolume * vol("SetMusicVol")
		sfx.Volume = A.SfxVolume * vol("SetSfxVol")
	end
	player:GetAttributeChangedSignal("SetMusicVol"):Connect(apply)
	player:GetAttributeChangedSignal("SetSfxVol"):Connect(apply)
	apply()
	Sound.music("main_theme")
end

return Sound

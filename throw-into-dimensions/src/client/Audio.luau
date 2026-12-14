-- Audio v0.3: original soundtrack, ambience and effects packed in two files (tools/audio/compose.py).
-- Each piece is a region of its file (Sound.PlaybackRegion / LoopRegion). Three volume groups the
-- player controls (Music, SFX, Ambience), crossfades between areas and ducking for big reveals.
-- While the IDs in Shared.AudioIds are empty, effects fall back to sounds bundled with Roblox.

local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ids = require(Shared.AudioIds)
local Map = require(Shared.Generated.AudioMap)

local Audio = {}

-- built-in fallbacks (rbxasset sounds ship with every Roblox client)
local BUILTIN = {
	click = "rbxasset://sounds/clickfast.wav",
	ping = "rbxasset://sounds/electronicpingshort.wav",
	whoosh = "rbxasset://sounds/swoosh.wav",
	boom = "rbxasset://sounds/collide.wav",
	splash = "rbxasset://sounds/impact_water.mp3",
}
local FALLBACK: { [string]: { string | number } } = {
	ui_click = { "click", 1.2, 0.4 }, ui_hover = { "click", 2, 0.12 }, ui_open = { "click", 0.9, 0.4 }, ui_close = { "click", 0.7, 0.35 },
	ui_tab = { "click", 1.4, 0.35 }, ui_error = { "click", 0.5, 0.5 }, buy = { "ping", 1.3, 0.6 }, coin = { "ping", 1.8, 0.35 },
	ether_tick = { "ping", 2.2, 0.15 }, notify = { "ping", 1.2, 0.4 }, quest_done = { "ping", 1.5, 0.7 }, achievement = { "ping", 1, 0.8 },
	record = { "ping", 1.6, 0.7 }, key_unlock = { "ping", 0.8, 0.8 }, charge_full = { "ping", 2, 0.4 }, perfect = { "ping", 1.6, 0.8 },
	good = { "ping", 1.3, 0.4 }, throw_swing = { "whoosh", 1.2, 0.6 }, launch = { "whoosh", 0.8, 0.8 }, portal_enter = { "whoosh", 0.6, 0.9 },
	zone_cross = { "whoosh", 1.4, 0.6 }, sonic_boom = { "boom", 0.6, 0.8 }, land_ground = { "boom", 0.8, 0.8 }, land_water = { "splash", 1, 0.8 },
	barrier_crash = { "boom", 0.5, 1 }, count_tick = { "click", 1.6, 0.25 }, tier_up = { "ping", 1, 0.6 }, silhouette = { "whoosh", 0.7, 0.5 },
	reveal_hit = { "boom", 0.7, 0.9 }, stamp_Common = { "ping", 1.4, 0.4 }, stamp_Uncommon = { "ping", 1.2, 0.5 }, stamp_Rare = { "ping", 1, 0.6 },
	stamp_Epic = { "ping", 0.85, 0.7 }, stamp_Legendary = { "ping", 0.7, 0.8 }, stamp_Mythic = { "boom", 0.5, 1 }, stamp_Anomaly = { "boom", 0.35, 1 },
	size_step = { "boom", 1.2, 0.7 }, mutation_spin = { "click", 1.8, 0.2 }, mutation_land = { "ping", 1.8, 0.8 }, beam_send = { "whoosh", 1.6, 0.5 },
	glitch = { "click", 0.3, 0.8 }, signal_lost = { "click", 0.25, 0.8 }, rep_good = { "click", 1.2, 0.4 }, rep_perfect = { "ping", 1.5, 0.5 },
	rep_miss = { "click", 0.6, 0.3 }, combo_up = { "ping", 1.9, 0.4 }, frenzy = { "ping", 0.9, 0.8 }, flex = { "boom", 1, 0.6 },
	challenge = { "ping", 1.1, 0.6 }, plate_on = { "boom", 1.5, 0.5 }, creature_roar = { "boom", 0.4, 0.7 }, creature_chirp = { "ping", 2.2, 0.25 },
	creature_hop = { "click", 0.8, 0.3 },
}

local groups: { [string]: SoundGroup } = {}
local bed: SoundGroup -- music tracks (ducked)
local cues: SoundGroup -- rarity cues (never ducked)
local holder: Folder
local volumes = { music = 0.8, sfx = 1, amb = 0.7 }
local duckDepth = 1
local started = false

local function group(name: string, parent: Instance): SoundGroup
	local g = parent:FindFirstChild(name) :: SoundGroup?
	if not g then
		local n = Instance.new("SoundGroup")
		n.Name = name
		n.Parent = parent
		g = n
	end
	return g :: SoundGroup
end

function Audio.hasMusic(): boolean
	return Ids.Music ~= nil and Ids.Music ~= ""
end

function Audio.hasSfx(): boolean
	return Ids.Sfx ~= nil and Ids.Sfx ~= ""
end

function Audio.start()
	if started then
		return
	end
	started = true
	groups.Music = group("Music", SoundService)
	groups.SFX = group("SFX", SoundService)
	groups.Ambience = group("Ambience", SoundService)
	bed = group("Bed", groups.Music)
	cues = group("Cues", groups.Music)
	holder = Instance.new("Folder")
	holder.Name = "TIDAudio"
	holder.Parent = SoundService
	Audio.setVolumes(volumes.music, volumes.sfx, volumes.amb)
	task.spawn(function()
		local list = {}
		for _, id in { Ids.Music, Ids.Sfx } do
			if id and id ~= "" then
				local s = Instance.new("Sound")
				s.SoundId = id
				table.insert(list, s)
			end
		end
		if #list > 0 then
			pcall(function()
				ContentProvider:PreloadAsync(list)
			end)
		end
	end)
end

function Audio.setVolumes(music: number?, sfx: number?, amb: number?)
	volumes.music = music or volumes.music
	volumes.sfx = sfx or volumes.sfx
	volumes.amb = amb or volumes.amb
	if groups.Music then
		groups.Music.Volume = volumes.music
		groups.SFX.Volume = volumes.sfx
		groups.Ambience.Volume = volumes.amb * duckDepth ^ 0.5
	end
end

function Audio.volumes()
	return volumes.music, volumes.sfx, volumes.amb
end

-- ---------------------------------------------------------------- one-shot effects
local function regionSound(fileId: string, region, groupName: string, loop: boolean): Sound
	local s = Instance.new("Sound")
	s.SoundId = fileId
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(region.start, region.start + region.length)
	if loop then
		s.Looped = true
		s.LoopRegion = NumberRange.new(region.start, region.start + region.length)
	end
	s.TimePosition = region.start
	s.SoundGroup = groups[groupName]
	return s
end

type PlayOpts = { pitch: number?, volume: number?, at: Instance?, loop: boolean? }

-- Plays an effect by name. With opts.at (a BasePart/Attachment) the sound is 3D. Returns the Sound.
function Audio.play(name: string, opts: PlayOpts?): Sound?
	if not started then
		Audio.start()
	end
	local o = opts or {}
	local s: Sound
	local length: number
	local region = Map.sfx[name]
	if Audio.hasSfx() and region then
		s = regionSound(Ids.Sfx, region, "SFX", o.loop == true)
		length = region.length
		s.Volume = o.volume or 0.8
		s.PlaybackSpeed = o.pitch or 1
	else
		local fb = FALLBACK[name]
		if not fb then
			return nil
		end
		s = Instance.new("Sound")
		s.SoundId = BUILTIN[fb[1] :: string]
		s.SoundGroup = groups.SFX
		s.Looped = o.loop == true
		length = 3
		s.Volume = (o.volume or 0.8) * (fb[3] :: number)
		s.PlaybackSpeed = (o.pitch or 1) * (fb[2] :: number)
	end
	if o.at then
		s.RollOffMaxDistance = 260
		s.RollOffMinDistance = 18
		s.Parent = o.at
	else
		s.Parent = holder
	end
	s:Play()
	if not s.Looped then
		task.delay(length / math.max(s.PlaybackSpeed, 0.05) + 0.25, function()
			s:Destroy()
		end)
	end
	return s
end

-- ---------------------------------------------------------------- music and ambience
type Channel = { sounds: { [string]: Sound }, current: string?, groupName: string, parent: SoundGroup? }
local musicCh: Channel = { sounds = {}, current = nil, groupName = "Music", parent = nil }
local ambCh: Channel = { sounds = {}, current = nil, groupName = "Ambience", parent = nil }

local function channelSound(ch: Channel, name: string): Sound?
	local s = ch.sounds[name]
	if s then
		return s
	end
	local region = Map.music[name]
	if not region or not Audio.hasMusic() then
		return nil
	end
	local n = regionSound(Ids.Music, region, ch.groupName, region.loop)
	n.SoundGroup = if ch == musicCh then bed else groups.Ambience
	n.Volume = 0
	n.Name = name
	n.Parent = holder
	n:SetAttribute("Target", region.volume or 0.5)
	ch.sounds[name] = n
	return n
end

local function crossfade(ch: Channel, name: string?, seconds: number, restart: boolean?)
	if not started then
		Audio.start()
	end
	if ch.current == name and not restart then
		return
	end
	local old = ch.current and ch.sounds[ch.current]
	if old then
		local tw = TweenService:Create(old, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = 0 })
		tw:Play()
		local oldName = ch.current
		tw.Completed:Once(function()
			if ch.current ~= oldName and old.Volume <= 0.01 then
				old:Pause()
			end
		end)
	end
	ch.current = name
	if not name then
		return
	end
	local s = channelSound(ch, name)
	if not s then
		return
	end
	if restart or not s.IsPaused and not s.IsPlaying then
		s.TimePosition = Map.music[name].start
	end
	if s.IsPaused then
		s:Resume()
	elseif not s.IsPlaying then
		s:Play()
	end
	TweenService:Create(s, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = s:GetAttribute("Target") :: number }):Play()
end

function Audio.music(name: string?, seconds: number?, restart: boolean?)
	crossfade(musicCh, name, seconds or 1.5, restart)
end

function Audio.ambience(name: string?, seconds: number?)
	crossfade(ambCh, name, seconds or 2.5)
end

function Audio.currentMusic(): string?
	return musicCh.current
end

-- pitch-shift the current music (used by the odds counter to "rise")
function Audio.musicPitch(p: number)
	local s = musicCh.current and musicCh.sounds[musicCh.current]
	if s then
		s.PlaybackSpeed = p
	end
end

-- ---------------------------------------------------------------- ducking and cues
local duckTween: Tween?
function Audio.duck(depth: number, seconds: number)
	if not started then
		Audio.start()
	end
	duckDepth = depth
	if duckTween then
		duckTween:Cancel()
	end
	duckTween = TweenService:Create(bed, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Volume = depth })
	duckTween:Play()
	groups.Ambience.Volume = volumes.amb * depth ^ 0.5
end

function Audio.unduck(seconds: number?)
	Audio.duck(1, seconds or 1.5)
end

-- plays a rarity cue over the ducked music; returns its length (0 if there is no music file yet)
function Audio.cue(name: string): number
	if not started then
		Audio.start()
	end
	local region = Map.music[name]
	if not region or not Audio.hasMusic() then
		return 0
	end
	local s = regionSound(Ids.Music, region, "Music", false)
	s.SoundGroup = cues
	s.Volume = region.volume or 0.8
	s.Parent = holder
	s:Play()
	task.delay(region.length + 0.2, function()
		s:Destroy()
	end)
	return region.length
end

-- ---------------------------------------------------------------- looping effect helper (charge hum, etc.)
function Audio.loop(name: string, volume: number?): Sound?
	return Audio.play(name, { loop = true, volume = volume })
end

-- small helper: rapid repeated ticks with rising pitch (counters)
function Audio.tick(name: string, step: number, base: number?, spread: number?)
	Audio.play(name, { pitch = (base or 1) * 2 ^ ((step % 12) * (spread or 1) / 12), volume = 0.6 })
end

return Audio

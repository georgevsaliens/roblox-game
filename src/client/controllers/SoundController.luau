--!strict
-- Plays the game's flat (2D) sound effects through the Audio API: each sound in
-- config/Sounds gets a few AudioPlayers wired to the speakers, used in turn so rapid
-- shots can overlap.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage.Shared.config.Sounds)

local VOICES = 4

type Pool = { voices: { AudioPlayer }, nextVoice: number }

local SoundController = {}

local pools: { [string]: Pool } = {}

function SoundController.Init()
	local folder = Instance.new("Folder")
	folder.Name = "Sfx"
	folder.Parent = SoundService
	local speakers = Instance.new("AudioDeviceOutput")
	speakers.Parent = folder

	for name, asset in Sounds do
		local voices: { AudioPlayer } = {}
		for i = 1, VOICES do
			local voice = Instance.new("AudioPlayer")
			voice.Name = name
			voice.Asset = asset
			voice.Parent = folder
			local wire = Instance.new("Wire")
			wire.SourceInstance = voice
			wire.TargetInstance = speakers
			wire.Parent = voice
			voices[i] = voice
		end
		pools[name] = { voices = voices, nextVoice = 1 }
	end
end

function SoundController.Start() end

-- Plays the sound called `name` in config/Sounds (e.g. "FIRE").
function SoundController.play(name: string, volume: number?, speed: number?)
	local pool = pools[name]
	if not pool then
		return
	end
	local voice = pool.voices[pool.nextVoice]
	pool.nextVoice = pool.nextVoice % #pool.voices + 1
	voice.Volume = volume or 1
	voice.PlaybackSpeed = speed or 1
	voice.TimePosition = 0
	voice:Play()
end

return SoundController

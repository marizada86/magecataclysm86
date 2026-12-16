--!strict
-- Sons que já vêm com o Roblox (rbxasset): nada é enviado nem baixado.
-- A variação vem de tom e volume; o mesmo estouro vira trovão, explosão ou desabamento.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local FILES = {
	boom = "impact_explosion_03.mp3",
	wind = "action_falling.ogg",
	swing = "action_jump.mp3",
	heavy = "action_get_up.mp3",
	click = "volume_slider.ogg",
}

local group = Instance.new("SoundGroup")
group.Name = "CataSom"
group.Volume = 0.5
group.Parent = SoundService

local Sound = { muted = false, pitch = 1 } -- pitch: tom do conjunto de armas
local lastPlayed: { [string]: number } = {}

function Sound.toggle()
	Sound.muted = not Sound.muted
	group.Volume = if Sound.muted then 0 else 0.5
end

local function create(name: string, position: Vector3?, volume: number, speed: number): (Sound, Attachment?)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxasset://sounds/" .. (FILES :: any)[name]
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.SoundGroup = group
	if not position then
		sound.Parent = SoundService
		return sound, nil
	end
	local anchor = Instance.new("Attachment")
	anchor.Name = "Som"
	anchor.Parent = workspace.Terrain
	anchor.WorldPosition = position
	sound.RollOffMinDistance = 40
	sound.RollOffMaxDistance = 900
	sound.Parent = anchor
	return sound, anchor
end

-- um toque; o mesmo som não repete em menos de 60 ms
function Sound.play(name: string, position: Vector3?, volume: number, speed: number)
	local now = os.clock()
	local key = `{name}{math.round(speed * 4)}`
	if now - (lastPlayed[key] or 0) < 0.06 then
		return
	end
	lastPlayed[key] = now
	local sound, anchor = create(name, position, volume, if name == "click" then speed else speed * Sound.pitch)
	sound:Play()
	Debris:AddItem(anchor or sound, 6)
end

-- som contínuo; devolve quem move e quem desliga
function Sound.loop(name: string, position: Vector3, volume: number, speed: number): ((Vector3) -> (), () -> ())
	local sound, anchor = create(name, position, volume, speed)
	sound.Looped = true
	sound:Play()
	local holder = anchor :: Attachment
	return function(where: Vector3)
		holder.WorldPosition = where
	end, function()
		holder:Destroy()
	end
end

return Sound

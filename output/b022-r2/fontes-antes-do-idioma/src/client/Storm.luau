--!strict
-- Visual local do furacão e do feixe da Lança do Fim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Config"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Sound = require(script.Parent:WaitForChild("Sound"))

local GOLD, WHITE = Color3.fromRGB(255, 205, 80), Color3.fromRGB(255, 245, 215)
local WIND = Color3.fromRGB(150, 180, 160)

type Tornado = { start: Vector3, direction: Vector3, born: number, duration: number, scale: number, rings: { Part }, move: (Vector3) -> (), hush: () -> () }
type Beam = { caster: Player, angle: number, shown: number, parts: { Part }, length: number, radius: number, move: (Vector3) -> (), hush: () -> () }

local tornados: { [string]: Tornado } = {}
local beams: { [Player]: Beam } = {}

local Storm = {}

local function destroy(parts: { Part })
	for _, part in parts do
		part:Destroy()
	end
end

function Storm.startTornado(id: string, start: Vector3, direction: Vector3, duration: number, radius: number)
	-- no nível 1 é um redemoinho baixo e ralo; no 5, uma coluna enorme
	local power = Fx.growth("hurricane", radius)
	local rings = {}
	for level = 1, 7 + math.round(power * 5) do
		local ring = Fx.ghost("Vento", Enum.PartType.Cylinder, Vector3.one, CFrame.new(start), Fx.tint(WIND))
		ring.Material = Enum.Material.SmoothPlastic
		ring.Transparency = 0.45 - power * 0.08 + level * 0.022
		table.insert(rings, ring)
	end
	local move, hush = Sound.loop("wind", start, 0.8 + power * 1.4, 0.8 - power * 0.35)
	tornados[id] = {
		start = start,
		direction = direction,
		born = os.clock(),
		duration = duration,
		scale = 0.45 + power * 1.15,
		rings = rings,
		move = move,
		hush = hush,
	}
end

function Storm.stopTornado(id: string)
	local tornado = tornados[id]
	if tornado then
		destroy(tornado.rings)
		tornado.hush()
		tornados[id] = nil
	end
end

function Storm.startBeam(caster: Player, angle: number, length: number, radius: number)
	Storm.stopBeam(caster)
	local parts = {
		Fx.ghost("FeixeNucleo", Enum.PartType.Cylinder, Vector3.one, CFrame.new(), Fx.tint(WHITE, true)),
		Fx.ghost("FeixeAura", Enum.PartType.Cylinder, Vector3.one, CFrame.new(), Fx.tint(GOLD)),
		Fx.ghost("FeixeBoca", Enum.PartType.Ball, Vector3.one, CFrame.new(), Fx.tint(GOLD)),
		Fx.ghost("FeixeArma", Enum.PartType.Block, Vector3.one, CFrame.new(), WHITE),
	}
	parts[1].Transparency = 0.15
	parts[2].Transparency = 0.8
	parts[3].Transparency = 0.35
	local root = caster.Character and caster.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		Sound.play("boom", root.Position, 2, 0.8)
	end
	local move, hush = Sound.loop("wind", if root then root.Position else Vector3.zero, 1.5, 1.8)
	beams[caster] = { caster = caster, angle = angle, shown = angle, parts = parts, length = length, radius = radius, move = move, hush = hush }
end

function Storm.aimBeam(caster: Player, angle: number)
	local beam = beams[caster]
	if beam then
		beam.angle = angle
	end
end

function Storm.stopBeam(caster: Player)
	local beam = beams[caster]
	if beam then
		destroy(beam.parts)
		beam.hush()
		beams[caster] = nil
	end
end

function Storm.reset()
	for id in tornados do
		Storm.stopTornado(id)
	end
	for caster in beams do
		Storm.stopBeam(caster)
	end
end

RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local H, L = Config.Hurricane, Config.Lance
	for id, tornado in tornados do
		local age = now - tornado.born
		if age > tornado.duration then
			Storm.stopTornado(id)
			continue
		end
		local center = tornado.start + tornado.direction * H.Speed * age
		for level, ring in tornado.rings do
			local scale = tornado.scale
			local radius = (3 + level * level * 0.13) * scale
			local sway = Vector3.new(math.sin(age * 4 + level * 0.7), 0, math.cos(age * 4 + level * 0.7)) * level * 0.45 * scale
			ring.Size = Vector3.new(4 * scale, radius * 2, radius * 2)
			ring.CFrame = CFrame.new(center + sway + Vector3.new(0, level * 4.2 * scale, 0))
				* CFrame.Angles(0, age * (14 - level * 0.6), 0)
				* CFrame.Angles(0, 0, math.rad(90))
		end
		tornado.move(center)
		Fx.carry(center, 27 * tornado.scale)
	end

	for caster, beam in beams do
		local character = caster.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			Storm.stopBeam(caster)
			continue
		end
		local turn = (beam.angle - beam.shown + math.pi) % (math.pi * 2) - math.pi
		beam.shown += turn * math.min(dt * 12, 1)
		local way = Vector3.new(math.cos(beam.shown), 0, math.sin(beam.shown))
		local from = root.Position + way * L.Start
		beam.move(from)
		local length, radius = beam.length, beam.radius
		local middle = from + way * length / 2
		local pulse = 1 + math.sin(now * 40) * 0.12
		local aligned = CFrame.lookAt(middle, middle + way) * CFrame.Angles(0, math.rad(90), 0)
		beam.parts[1].Size = Vector3.new(length, radius * 0.3 * pulse, radius * 0.3 * pulse)
		beam.parts[1].CFrame = aligned
		beam.parts[2].Size = Vector3.new(length, radius * 0.75 * pulse, radius * 0.75 * pulse)
		beam.parts[2].CFrame = aligned
		beam.parts[3].Size = Vector3.one * radius * 0.4 * pulse
		beam.parts[3].CFrame = CFrame.new(from)
		-- liga a ponta da lança à boca do feixe
		local tip = Fx.tip(caster)
		local hold = if tip then tip.Position else from
		local reach = math.max((from - hold).Magnitude, 0.1)
		beam.parts[4].Size = Vector3.new(0.6 * pulse, 0.6 * pulse, reach)
		beam.parts[4].CFrame = CFrame.lookAt((from + hold) / 2, from)
	end
end)

return Storm

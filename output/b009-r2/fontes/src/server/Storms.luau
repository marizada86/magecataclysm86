--!strict
-- Destruições contínuas: furacão e Lança do Fim. Rodam em passos no servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Config = require(shared_:WaitForChild("Config"))
local Rules = require(shared_:WaitForChild("Rules"))
local Ground = require(script.Parent:WaitForChild("Ground"))
local Structures = require(script.Parent:WaitForChild("Structures"))

local Storms = {}

export type Stats = { Damage: number, Radius: number, Range: number, Cooldown: number }

-- alive devolve false quando um reset ou a saída do jogador cancela a magia.
function Storms.hurricane(
	start: Vector3,
	direction: Vector3,
	stats: Stats,
	alive: () -> boolean,
	onStep: (breaks: { Structures.Break }) -> ()
)
	local H = Config.Hurricane
	local half = Ground.half()
	local previous = start
	local travelled = 0
	while travelled < stats.Range do
		task.wait(H.Step)
		if not alive() then
			return
		end
		travelled += H.Speed * H.Step
		local position = start + direction * travelled
		if math.abs(position.X) > half or math.abs(position.Z) > half then
			return
		end
		Ground.trench(previous, position, stats.Radius * 0.75, H.TrailDepth, "Ground")
		previous = position
		onStep(Structures.vortex(Ground.surface(position), stats.Radius, H.Lift, stats.Damage))
	end
end

-- direction devolve para onde o jogador está mirando; o giro é limitado.
function Storms.lance(
	origin: () -> Vector3?,
	direction: () -> Vector3,
	stats: Stats,
	alive: () -> boolean,
	onStep: (angle: number, breaks: { Structures.Break }) -> ()
)
	local L = Config.Lance
	local first = direction()
	local angle = math.atan2(first.Z, first.X)
	local carved: number? = nil
	local elapsed = 0
	local hurt: { [BasePart]: boolean } = {}
	while elapsed < L.Duration do
		local from = origin()
		if not from or not alive() then
			return
		end
		local wanted = direction()
		angle = Rules.turn(angle, math.atan2(wanted.Z, wanted.X), math.rad(L.TurnDegrees) * L.Step)
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local a = from + way * L.Start
		local b = a + way * stats.Range
		-- cava de novo só quando o feixe varreu o bastante
		if not carved or math.abs(angle - carved) > math.rad(2.5) then
			Ground.bore(a, b, stats.Radius)
			carved = angle
		end
		onStep(angle, Structures.beam(a, b, stats.Radius, L.Impulse, stats.Damage, hurt))
		task.wait(L.Step)
		elapsed += L.Step
	end
end

return Storms

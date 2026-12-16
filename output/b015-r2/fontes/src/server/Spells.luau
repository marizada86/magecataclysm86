--!strict
-- O que cada magia faz no mapa. O servidor decide; os clientes só mostram.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Config = require(shared_:WaitForChild("Config"))
local Rules = require(shared_:WaitForChild("Rules"))
local Ground = require(script.Parent:WaitForChild("Ground"))
local Structures = require(script.Parent:WaitForChild("Structures"))

local Spells = {}

export type Stats = { Damage: number, Radius: number, Range: number, Cooldown: number }

-- A bola explode onde bate; perto do chão deixa uma marca queimada.
function Spells.fireball(impact: Vector3, damage: number, radius: number, level: number): { Structures.Break }
	local ground = Ground.surface(impact)
	if impact.Y - ground.Y <= radius * 0.5 then
		Ground.crater(ground, radius * 0.7, 2 + level)
	end
	return Structures.burst(impact, radius, damage, 45 + level * 8)
end

function Spells.meteor(target: Vector3, stats: Stats): { Structures.Break }
	local radius = stats.Radius
	local crater = radius * 0.55
	Ground.crater(target, crater, crater * 0.45, true)
	return Structures.blast(target, radius, radius * 0.28, crater, radius * 0.75, Config.Meteor.Impulse, stats.Damage)
end

-- Devolve as pontas do corte para o efeito visual.
function Spells.slash(
	origin: Vector3,
	direction: Vector3,
	charged: boolean,
	stats: Stats
): (Vector3, Vector3, { Structures.Break })
	local S = Config.Slash
	local cut = if charged then S.Charged else S.Quick
	local a = Ground.surface(origin + direction * S.Start)
	-- o corte carregado é mais longo, mais largo e mais forte
	local width = stats.Radius * (if charged then 1.6 else 1)
	local b = Ground.surface(a + direction * stats.Range * (if charged then 2.2 else 1))
	Ground.trench(a, b, width, math.min(width * 1.3, cut.Depth))
	local damage = stats.Damage + (if charged then 1 else 0)
	return a, b, Structures.slash(a, b, width, S.Height, cut.Impulse, damage)
end

-- points: mão, ponto atingido e saltos em cadeia; cracks: linhas rachadas no chão.
function Spells.bolt(
	origin: Vector3,
	impact: Vector3,
	stats: Stats
): ({ Vector3 }, { { Vector3 } }, { Structures.Break })
	local B = Config.Bolt
	local craterRadius = stats.Radius * 0.55
	local random = Random.new()
	local ground = Ground.surface(impact)
	-- só abre cratera e rachaduras quando o raio pega perto do chão
	local onGround = impact.Y - ground.Y <= 8
	local chain = Structures.highest(impact, B.ChainRadius, B.ChainCount, 14)

	local cracks: { { Vector3 } } = {}
	for index = 1, if onGround then B.Cracks else 0 do
		local angle = (index + random:NextNumber(-0.3, 0.3)) / B.Cracks * math.pi * 2
		local line: { Vector3 } = {}
		for _, point in
			Rules.crack(impact.X, impact.Z, angle, B.CrackSteps, B.CrackStep, function()
				return random:NextNumber()
			end)
		do
			table.insert(line, Ground.surface(Vector3.new(point[1], 0, point[2])))
		end
		table.insert(cracks, line)
	end

	if onGround then
		Ground.crater(ground, craterRadius, B.CraterDepth)
	end
	for _, line in cracks do
		for index = 1, #line - 1 do
			Ground.trench(line[index], line[index + 1], B.CrackWidth, B.CrackDepth)
		end
	end

	local crater = if onGround then craterRadius else 0
	local breaks = Structures.blast(impact, stats.Radius, 4, crater, stats.Radius, B.Impulse, stats.Damage)
	local points = { origin, impact }
	for _, position in chain do
		table.insert(points, position)
		local chainRadius = stats.Radius * 0.5
		for _, item in Structures.blast(position, chainRadius, 2, 0, chainRadius, B.Impulse, stats.Damage) do
			table.insert(breaks, item)
		end
	end
	return points, cracks, breaks
end

return Spells

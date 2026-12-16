--!strict
-- Regras puras, sem instâncias do Roblox, testadas em tests/rules.luau.
local Rules = {}

-- Esfera de ar que abre uma cratera de raio R e profundidade d no chão plano.
-- Devolve o raio da esfera e a altura do centro acima do chão.
function Rules.craterSphere(radius: number, depth: number): (number, number)
	local sphere = (radius * radius + depth * depth) / (2 * depth)
	return sphere, sphere - depth
end

-- Material queimado conforme a distância horizontal; noise em [0, 1).
function Rules.burnMaterial(distance: number, radius: number, noise: number): string?
	if distance < radius * 0.55 then
		return if noise < 0.35 then "CrackedLava" else "Basalt"
	elseif distance < radius * 1.05 then
		return "Basalt"
	elseif distance < radius * 1.45 then
		-- borda irregular
		return if noise < 1 - (distance - radius * 1.05) / (radius * 0.4) then "Asphalt" else nil
	end
	return nil
end

-- Peças que continuam apoiadas: ligadas, por vizinhas vivas, a alguma peça no chão.
function Rules.supported(adjacency: { { number } }, alive: { boolean }, grounded: { boolean }): { boolean }
	local result: { boolean } = {}
	local queue: { number } = {}
	for index = 1, #adjacency do
		result[index] = false
		if alive[index] and grounded[index] then
			result[index] = true
			table.insert(queue, index)
		end
	end
	local head = 1
	while head <= #queue do
		for _, neighbor in adjacency[queue[head]] do
			if alive[neighbor] and not result[neighbor] then
				result[neighbor] = true
				table.insert(queue, neighbor)
			end
		end
		head += 1
	end
	return result
end

-- Distância no plano entre um ponto e o segmento a-b.
function Rules.segmentDistance(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local length = dx * dx + dz * dz
	local t = if length == 0 then 0 else math.clamp(((px - ax) * dx + (pz - az) * dz) / length, 0, 1)
	local x, z = ax + dx * t - px, az + dz * t - pz
	return math.sqrt(x * x + z * z)
end

-- Rachadura em zigue-zague a partir de (x, z); roll devolve um número em [0, 1).
function Rules.crack(x: number, z: number, angle: number, steps: number, step: number, roll: () -> number): { { number } }
	local points = { { x, z } }
	for _ = 1, steps do
		local heading = angle + (roll() - 0.5) * 1.4
		x += math.cos(heading) * step
		z += math.sin(heading) * step
		table.insert(points, { x, z })
	end
	return points
end

-- Gira o ângulo atual em direção ao desejado pelo caminho curto, no máximo maxStep.
function Rules.turn(current: number, wanted: number, maxStep: number): number
	local difference = (wanted - current + math.pi) % (math.pi * 2) - math.pi
	return current + math.clamp(difference, -maxStep, maxStep)
end

local RESISTANCE: { [string]: number } = {
	Sand = 2, -- reboco
	Slate = 3, -- telha
	Cobblestone = 4,
	Brick = 5,
	Marble = 6,
	Concrete = 4,
	Metal = 5,
}
-- Quanto de dano uma peça aguenta, pelo material (madeira, folha, tecido e vidro: 1).
function Rules.resistance(material: string): number
	return RESISTANCE[material] or 1
end

function Rules.stars(seconds: number, three: number, two: number): number
	return if seconds <= three then 3 elseif seconds <= two then 2 else 1
end

function Rules.validTarget(x: number, y: number, z: number, halfSize: number, minY: number, maxY: number): boolean
	-- comparações com NaN são falsas, então NaN também é recusado
	return math.abs(x) <= halfSize and math.abs(z) <= halfSize and y >= minY and y <= maxY
end

return Rules

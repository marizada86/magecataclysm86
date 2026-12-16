--!strict
-- Números do movimento e a conta do teleporte, sem serviços do Roblox para testar fora do Studio.
local Movement = {}

Movement.BaseJump = 7.2 -- altura do pulo sem as botas

-- valor de cada atributo nos níveis 1 a 5
Movement.Stats = {
	speed = { Speed = { 32, 37, 43, 49, 56 } },
	boots = {
		Jump = { 18, 24, 30, 37, 45 }, -- altura do pulo
		Glide = { 22, 18, 14, 11, 8 }, -- queda máxima ao planar
	},
	teleport = {
		Range = { 45, 60, 80, 105, 135 },
		Cooldown = { 8, 7, 6, 5, 4 },
	},
}

local MARGIN = 4 -- não encosta na borda da área

-- ponto de chegada: na direção do alvo, até o alcance e dentro da área da cidade
function Movement.blink(
	fromX: number,
	fromZ: number,
	toX: number,
	toZ: number,
	range: number,
	half: number
): (number, number)
	local dx, dz = toX - fromX, toZ - fromZ
	local far = math.sqrt(dx * dx + dz * dz)
	if far > range then
		dx, dz = dx / far * range, dz / far * range
	end
	local edge = half - MARGIN
	return math.clamp(fromX + dx, -edge, edge), math.clamp(fromZ + dz, -edge, edge)
end

return Movement

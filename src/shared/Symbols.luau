--!strict
-- O símbolo de cada magia: traços num quadrado de -1 a 1 (x para a direita, y para cima).
-- Um só desenho alimenta o círculo no chão e os botões. Sem serviços, para testar fora do Studio.
local Symbols = {}

export type Stroke = { number } -- { x1, y1, x2, y2 }
export type Symbol = { color: { number }, strokes: { Stroke } }

local function path(strokes: { Stroke }, points: { { number } })
	for index = 2, #points do
		local a, b = points[index - 1], points[index]
		table.insert(strokes, { a[1], a[2], b[1], b[2] })
	end
end

local function symbol(color: { number }, ...: { { number } }): Symbol
	local strokes: { Stroke } = {}
	for _, points in { ... } do
		path(strokes, points)
	end
	return { color = color, strokes = strokes }
end

local function spiral(): { { number } }
	local points = {}
	for step = 0, 22 do
		local t = step / 22
		local angle, radius = t * math.pi * 4.4, 0.1 + 0.85 * t
		table.insert(points, { math.cos(angle) * radius, math.sin(angle) * radius })
	end
	return points
end

local function star(x: number, y: number, size: number): { { number } }
	local points = {}
	for step = 0, 5 do
		local angle = math.rad(90 + step * 144)
		table.insert(points, { x + math.cos(angle) * size, y + math.sin(angle) * size })
	end
	return points
end

Symbols.List = {
	-- chama torta com outra por dentro
	fire = symbol({ 255, 130, 40 }, {
		{ 0.15, 1 },
		{ 0.2, 0.55 },
		{ 0.65, 0.05 },
		{ 0.65, -0.5 },
		{ 0.3, -0.95 },
		{ -0.3, -0.95 },
		{ -0.65, -0.5 },
		{ -0.62, 0.05 },
		{ -0.45, 0.45 },
		{ -0.25, 0.05 },
		{ -0.25, 0.55 },
		{ 0.15, 1 },
	}, { { 0, 0.05 }, { 0.3, -0.45 }, { 0.15, -0.75 }, { -0.15, -0.75 }, { -0.3, -0.45 }, { 0, 0.05 } }),
	bolt = symbol(
		{ 130, 200, 255 },
		{ { 0.35, 1 }, { -0.45, 0.05 }, { 0.05, 0.05 }, { -0.35, -1 }, { 0.55, 0.15 }, { 0.05, 0.15 }, { 0.35, 1 } }
	),
	hurricane = symbol({ 90, 230, 190 }, spiral()),
	-- duas lâminas cruzadas com guarda
	slash = symbol(
		{ 225, 232, 245 },
		{ { -0.75, -0.75 }, { 0.75, 0.75 } },
		{ { 0.75, -0.75 }, { -0.75, 0.75 } },
		{ { -0.7, -0.25 }, { -0.25, -0.7 } },
		{ { 0.7, -0.25 }, { 0.25, -0.7 } }
	),
	-- estrela com cauda
	meteor = symbol(
		{ 255, 75, 65 },
		star(-0.32, -0.32, 0.65),
		{ { 0.1, 0.15 }, { 0.85, 0.95 } },
		{ { -0.35, 0.4 }, { 0.2, 0.95 } },
		{ { 0.4, -0.25 }, { 0.95, 0.35 } }
	),
	-- ponta de lança em losango
	lance = symbol(
		{ 255, 200, 70 },
		{ { 0, 1 }, { 0.45, 0.35 }, { 0, -0.3 }, { -0.45, 0.35 }, { 0, 1 } },
		{ { 0, -0.3 }, { 0, -1 } },
		{ { -0.35, -0.6 }, { 0.35, -0.6 } }
	),
} :: { [string]: Symbol }

return Symbols

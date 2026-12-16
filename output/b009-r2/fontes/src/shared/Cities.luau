--!strict
-- As cidades jogáveis. half é a metade do lado da área onde se pode mirar;
-- three e two são os tempos (s) para três e duas estrelas.
local Cities = {}

export type City = {
	id: string,
	name: string,
	pass: boolean, -- exige o game pass
	half: number,
	three: number,
	two: number,
	sea: { number }?, -- {x0, z0, x1, z1, nível}: onde a água volta depois de cavada
}

Cities.List = {
	{ id = "vila", name = "Vila do Vale", pass = false, half = 192, three = 120, two = 210 },
	{ id = "reino", name = "Reino do Vale", pass = false, half = 384, three = 240, two = 420 },
	{ id = "moderna", name = "Cidade Moderna", pass = true, half = 192, three = 180, two = 300 },
	{ id = "porto", name = "Porto na Neve", pass = true, half = 192, three = 180, two = 300, sea = { -192, -192, 192, -70, -3 } },
} :: { City }

function Cities.find(id: unknown): City?
	for _, city in Cities.List do
		if city.id == id then
			return city
		end
	end
	return nil
end

function Cities.allowed(id: unknown, hasPass: boolean): boolean
	local city = Cities.find(id)
	return city ~= nil and (hasPass or not city.pass)
end

return Cities

--!strict
-- Skins de personagem e conjuntos de armas: só aparência. Cores em {r, g, b}.
local Skins = {}

export type Color = { number }
export type Skin = {
	id: string,
	name: string,
	set: string, -- nome do conjunto de armas do mesmo tema
	free: boolean,
	-- roupa
	robe: Color,
	trim: Color,
	legs: Color,
	boots: Color,
	-- armas e efeitos
	grip: Color,
	shaft: Color,
	glow: Color, -- ponta, lâmina e efeitos
	spark: Color, -- segunda cor dos efeitos
	marker: Color, -- marcador de alvo: nunca parecido com o vermelho de "fora do alcance"
	pitch: number, -- tom dos sons
}

Skins.Default = "aprendiz"

Skins.List = {
	{
		id = "aprendiz", name = "{skin.aprendiz}", set = "{set.aprendiz}", free = true,
		robe = { 119, 115, 127 }, trim = { 74, 70, 80 }, legs = { 74, 70, 80 }, boots = { 58, 42, 32 },
		grip = { 90, 56, 36 }, shaft = { 104, 74, 50 }, glow = { 255, 154, 60 }, spark = { 255, 220, 130 },
		marker = { 255, 154, 60 }, pitch = 1,
	},
	{
		id = "campo", name = "{skin.campo}", set = "{set.campo}", free = true,
		robe = { 138, 90, 50 }, trim = { 217, 164, 65 }, legs = { 91, 70, 50 }, boots = { 51, 36, 26 },
		grip = { 90, 60, 30 }, shaft = { 122, 82, 40 }, glow = { 224, 122, 31 }, spark = { 227, 196, 107 },
		marker = { 240, 150, 40 }, pitch = 0.9,
	},
	{
		id = "arquimago", name = "{skin.arquimago}", set = "{set.arquimago}", free = false,
		robe = { 39, 64, 143 }, trim = { 232, 194, 74 }, legs = { 27, 44, 99 }, boots = { 20, 28, 64 },
		grip = { 39, 64, 143 }, shaft = { 232, 194, 74 }, glow = { 154, 107, 255 }, spark = { 232, 194, 74 },
		marker = { 170, 130, 255 }, pitch = 1.2,
	},
	{
		id = "batalha", name = "{skin.batalha}", set = "{set.batalha}", free = false,
		robe = { 89, 97, 109 }, trim = { 166, 51, 40 }, legs = { 53, 58, 68 }, boots = { 34, 37, 44 },
		grip = { 40, 42, 50 }, shaft = { 74, 80, 91 }, glow = { 255, 110, 40 }, spark = { 170, 180, 196 },
		marker = { 200, 214, 235 }, pitch = 0.8,
	},
	{
		id = "mares", name = "{skin.mares}", set = "{set.mares}", free = false,
		robe = { 31, 143, 150 }, trim = { 191, 243, 238 }, legs = { 20, 100, 106 }, boots = { 232, 215, 176 },
		grip = { 31, 143, 150 }, shaft = { 232, 215, 176 }, glow = { 79, 216, 255 }, spark = { 233, 253, 251 },
		marker = { 90, 220, 250 }, pitch = 1.1,
	},
	{
		id = "druida", name = "{skin.druida}", set = "{set.druida}", free = false,
		robe = { 79, 122, 52 }, trim = { 138, 90, 48 }, legs = { 61, 90, 40 }, boots = { 74, 51, 32 },
		grip = { 74, 51, 32 }, shaft = { 107, 74, 40 }, glow = { 143, 220, 74 }, spark = { 111, 159, 64 },
		marker = { 150, 230, 80 }, pitch = 0.85,
	},
	{
		id = "sombrio", name = "{skin.sombrio}", set = "{set.sombrio}", free = false,
		robe = { 43, 34, 51 }, trim = { 77, 255, 138 }, legs = { 28, 22, 36 }, boots = { 16, 12, 22 },
		grip = { 16, 12, 22 }, shaft = { 23, 18, 32 }, glow = { 77, 255, 138 }, spark = { 30, 150, 80 },
		marker = { 77, 255, 138 }, pitch = 0.7,
	},
	{
		id = "cacador", name = "{skin.cacador}", set = "{set.cacador}", free = false,
		robe = { 74, 52, 38 }, trim = { 120, 36, 34 }, legs = { 44, 34, 28 }, boots = { 28, 20, 16 },
		grip = { 60, 36, 24 }, shaft = { 112, 116, 124 }, glow = { 214, 228, 240 }, spark = { 255, 190, 80 },
		marker = { 214, 228, 240 }, pitch = 0.95,
	},
} :: { Skin }

function Skins.find(id: unknown): Skin?
	for _, skin in Skins.List do
		if skin.id == id then
			return skin
		end
	end
	return nil
end

-- o que vestir quando o id salvo não existe mais
function Skins.get(id: unknown): Skin
	return Skins.find(id) or Skins.List[1]
end

return Skins

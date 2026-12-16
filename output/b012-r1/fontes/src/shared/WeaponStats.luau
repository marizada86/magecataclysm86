--!strict
-- Atributos de cada arma por nível (1 a 5). Sem serviços do Roblox, para os testes.
-- Dano: resistência das peças vai de 1 (madeira) a 6 (mármore).
-- Raio: tamanho do golpe (largura, no corte). Range: alcance ou comprimento.
return {
	fire = {
		Damage = { 1, 2, 3, 4, 6 },
		Radius = { 8, 10, 13, 16, 20 },
		Range = { 90, 120, 150, 185, 220 },
		Cooldown = { 0.7, 0.6, 0.5, 0.42, 0.35 },
	},
	bolt = {
		Damage = { 2, 3, 4, 5, 6 },
		Radius = { 11, 13, 15, 17, 20 },
		Range = { 110, 135, 165, 195, 225 },
		Cooldown = { 1.8, 1.6, 1.4, 1.2, 1 },
	},
	hurricane = {
		Damage = { 2, 3, 4, 5, 6 },
		Radius = { 30, 34, 38, 43, 50 },
		Range = { 120, 145, 170, 200, 225 },
		Cooldown = { 3.5, 3.1, 2.7, 2.3, 2 },
	},
	-- as armas do passe começam contidas e só ficam devastadoras com upgrades
	slash = {
		Damage = { 1, 2, 3, 4, 6 },
		Radius = { 3, 4, 6, 9, 12 },
		Range = { 28, 40, 55, 80, 110 },
		Cooldown = { 0.7, 0.6, 0.5, 0.4, 0.3 },
	},
	meteor = {
		Damage = { 2, 3, 4, 5, 6 },
		Radius = { 30, 38, 47, 58, 72 },
		Range = { 120, 150, 190, 230, 280 },
		Cooldown = { 7, 6, 5.2, 4.5, 4 },
	},
	lance = {
		Damage = { 2, 3, 4, 5, 6 },
		Radius = { 5, 7, 10, 14, 19 },
		Range = { 100, 140, 200, 280, 380 },
		Cooldown = { 6, 5.5, 5, 4.5, 4 },
	},
}

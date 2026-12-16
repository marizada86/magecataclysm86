--!strict
-- Gera assets/moderna.rbxmx e assets/porto.rbxmx (uso, nesta pasta: lune run tools/build-cities [--force]).
-- Depois de editados no Studio, os arquivos são a fonte de verdade: não sobrescrever sem --force.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local random = 424242 -- sorteio fixo: as cidades saem iguais a cada geração
local function roll(low: number, high: number): number
	random = (random * 48271) % 2147483647
	return low + random / 2147483647 * (high - low)
end

local color = Color3.fromRGB
local CONCRETE, DARK, WHITE = color(188, 186, 180), color(70, 72, 80), color(232, 234, 236)
local GLASS, STEEL, SNOW = color(130, 190, 225), color(130, 138, 150), color(236, 242, 248)
local WOOD, BARK, PLASTER = color(122, 86, 56), color(104, 74, 50), color(226, 208, 172)
local RED, BLUE, YELLOW = color(172, 66, 52), color(62, 90, 150), color(226, 176, 66)
local BRICK, GREEN, ASPHALT = color(150, 80, 66), color(70, 130, 80), color(52, 52, 56)

local function model(name: string, parent: any)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function part(parent: any, name: string, size: any, cframe: any, tint: any, material: any, extra: { [string]: any }?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = tint
	p.Material = material
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if extra then
		for key, value in extra do
			(p :: any)[key] = value
		end
	end
	p.Parent = parent
	return p
end

local function box(parent: any, name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, tint: any, material: any, extra: { [string]: any }?)
	return part(parent, name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z), tint, material, extra)
end

-- mapa vazio com chão, praça de nascimento e pasta de construções
local function city(spawnZ: number)
	local map = model("Mapa", nil)
	local ground = model("BlocosDeTerreno", map)
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "Spawn"
	spawnLocation.Size = Vector3.new(12, 0.4, 12)
	spawnLocation.CFrame = CFrame.new(0, 0.2, spawnZ)
	spawnLocation.Anchored = true
	spawnLocation.CanCollide = false
	spawnLocation.Transparency = 1 -- uma placa visível ficaria flutuando sobre as crateras
	spawnLocation.Duration = 0
	spawnLocation.Parent = map
	return map, ground, model("Estruturas", map)
end

local function soil(ground: any, name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, material: any, tint: any)
	box(ground, name, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, tint, material)
end

local function save(path: string, map: any, structures: any)
	if fs.isFile(path) and not table.find(process.args, "--force") then
		print(`{path} já existe; use --force para sobrescrever edições manuais`)
		return
	end
	fs.writeFile(path, roblox.serializeModel({ map }, true))
	local count = 0
	for _, item in structures:GetDescendants() do
		if item:IsA("BasePart") and item.Parent.Name ~= "Arvore" then
			count += 1
		end
	end
	print(`{path}: {#structures:GetChildren()} construções e objetos, {count} peças que contam`)
end

-- ── Cidade Moderna ────────────────────────────────────────────────────────
do
	local map, ground, structures = city(150)
	soil(ground, "Terra", -192, 192, -56, -4, -192, 192, Enum.Material.Ground, color(110, 88, 62))
	soil(ground, "Calcada", -192, 192, -4, 0, -192, 192, Enum.Material.Concrete, CONCRETE)
	-- ruas em grade
	for _, x in { -84, 0, 84 } do
		soil(ground, "Avenida", x - 12, x + 12, -4, 0, -192, 192, Enum.Material.Asphalt, ASPHALT)
	end
	for _, z in { -96, 0, 96 } do
		soil(ground, "Rua", -192, 192, -4, 0, z - 12, z + 12, Enum.Material.Asphalt, ASPHALT)
	end

	-- prédio em andares: 4 colunas, vidro com faixa de concreto e uma laje em quatro partes
	local function tower(x: number, z: number, width: number, depth: number, floors: number, tint: any)
		local m = model("Predio", structures)
		local hx, hz = width / 2, depth / 2
		for floor = 0, floors - 1 do
			local y = floor * 8
			for _, cx in { -hx + 1.5, hx - 1.5 } do
				for _, cz in { -hz + 1.5, hz - 1.5 } do
					box(m, "Coluna", x + cx, y + 3.5, z + cz, 3, 7, 3, tint, Enum.Material.Concrete)
				end
			end
			for _, side in { -1, 1 } do
				local alongX, alongZ = width - 6, depth - 6
				box(m, "Faixa", x, y + 1, z + side * (hz - 1), alongX, 2, 1.2, tint, Enum.Material.Concrete)
				box(m, "Vidro", x, y + 4.5, z + side * (hz - 1), alongX, 5, 0.6, GLASS, Enum.Material.Glass, { Transparency = 0.35 })
				box(m, "Faixa", x + side * (hx - 1), y + 1, z, 1.2, 2, alongZ, tint, Enum.Material.Concrete)
				box(m, "Vidro", x + side * (hx - 1), y + 4.5, z, 0.6, 5, alongZ, GLASS, Enum.Material.Glass, { Transparency = 0.35 })
			end
			for _, cx in { -hx / 2, hx / 2 } do
				for _, cz in { -hz / 2, hz / 2 } do
					box(m, "Laje", x + cx, y + 7.5, z + cz, hx, 1, hz, DARK, Enum.Material.Concrete)
				end
			end
		end
		local top = floors * 8
		box(m, "Casa de maquinas", x, top + 2.5, z, width * 0.4, 5, depth * 0.4, STEEL, Enum.Material.Metal)
		if floors >= 9 then
			box(m, "Antena", x, top + 12, z, 0.8, 14, 0.8, STEEL, Enum.Material.Metal)
			box(m, "Luz", x, top + 20, z, 1.6, 2, 1.6, color(230, 70, 60), Enum.Material.Neon)
		end
	end

	local tints = { WHITE, CONCRETE, color(196, 164, 136), color(120, 128, 146) }
	local lots = {
		{ -138, -144, 5 }, { -42, -144, 8 }, { 42, -144, 11 }, { 138, -144, 6 },
		{ -138, -48, 9 }, { -42, -48, 13 }, { 42, -48, 10 }, { 138, -48, 7 },
		{ -138, 48, 6 }, { -42, 48, 7 }, { 42, 48, 9 }, { 138, 48, 5 },
	}
	for index, lot in lots do
		tower(lot[1], lot[2], 32, 28, lot[3], tints[(index - 1) % #tints + 1])
	end

	-- quadras do sul: lojas baixas e um parque com a praça de nascimento
	for _, x in { -138, 138 } do
		local m = model("Loja", structures)
		for column = -2, 2 do
			box(m, "Parede", x + column * 8, 5, 130, 8, 10, 2, BRICK, Enum.Material.Brick)
			box(m, "Parede", x + column * 8, 5, 158, 8, 10, 2, BRICK, Enum.Material.Brick)
			box(m, "Teto", x + column * 8, 11, 144, 8, 2, 30, DARK, Enum.Material.Slate)
			box(m, "Toldo", x + column * 8, 8, 127.5, 8, 0.6, 3, if column % 2 == 0 then RED else WHITE, Enum.Material.Fabric)
		end
		box(m, "Letreiro", x, 15, 130, 26, 6, 1, YELLOW, Enum.Material.Neon)
	end
	for _, spot in { { -48, 132 }, { -60, 168 }, { -30, 170 }, { 48, 132 }, { 60, 168 }, { 30, 170 } } do
		local m = model("Arvore", structures)
		box(m, "Tronco", spot[1], 4, spot[2], 2.4, 8, 2.4, BARK, Enum.Material.Wood)
		box(m, "Copa", spot[1], 11, spot[2], 10, 6, 10, GREEN, Enum.Material.Grass)
	end

	local function car(x: number, z: number, turned: boolean, tint: any)
		local m = model("Carro", structures)
		local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, if turned then math.rad(90) else 0, 0)
		local function piece(name: string, offset: any, size: any, shade: any, material: any)
			part(m, name, size, frame * CFrame.new(offset.X, offset.Y, offset.Z), shade, material)
		end
		for _, dx in { -2.6, 2.6 } do
			for _, dz in { -3.5, 3.5 } do
				piece("Roda", Vector3.new(dx, 1, dz), Vector3.new(0.8, 2, 2), DARK, Enum.Material.Wood)
			end
		end
		piece("Lataria", Vector3.new(0, 2.6, 0), Vector3.new(5.6, 1.4, 11), tint, Enum.Material.Metal)
		piece("Cabine", Vector3.new(0, 4.3, 0.5), Vector3.new(5, 2, 5.5), GLASS, Enum.Material.Glass)
	end
	for index, z in { -170, -130, -60, -30, 40, 70, 120, 170 } do
		car(if index % 2 == 0 then 5 else -5, z, false, ({ RED, BLUE, YELLOW, WHITE })[index % 4 + 1])
		car(if index % 2 == 0 then -89 else 89, z + 12, false, ({ YELLOW, WHITE, RED, BLUE })[index % 4 + 1])
	end
	for _, x in { -160, -55, 55, 160 } do
		car(x, -91, true, BLUE)
		car(x + 12, 101, true, RED)
	end

	for _, x in { -70, -14, 14, 70 } do
		for _, z in { -168, -110, -70, -20, 20, 70, 110 } do
			local m = model("Poste", structures)
			box(m, "Haste", x, 7, z, 0.8, 14, 0.8, STEEL, Enum.Material.Metal)
			box(m, "Lampada", x, 14.6, z, 2, 1.2, 2, color(255, 236, 170), Enum.Material.Neon)
		end
	end
	save("assets/moderna.rbxmx", map, structures)
end

-- ── Porto na Neve ─────────────────────────────────────────────────────────
do
	local map, ground, structures = city(160)
	-- mar ao norte (z < -70), terra firme ao sul
	soil(ground, "Terra", -192, 192, -56, -4, -70, 192, Enum.Material.Ground, color(110, 88, 62))
	soil(ground, "Neve", -192, 192, -4, 0, -70, 192, Enum.Material.Snow, SNOW)
	soil(ground, "LeitoDoMar", -192, 192, -56, -16, -192, -70, Enum.Material.Rock, color(100, 100, 108))
	soil(ground, "Mar", -192, 192, -16, -3, -192, -70, Enum.Material.Water, color(60, 110, 140))

	local function house(x: number, z: number, width: number, depth: number, rows: number, tint: any, material: any)
		local m = model("Casa", structures)
		local hx, hz = width / 2, depth / 2
		local columns = math.floor(width / 6)
		local step = width / columns
		for row = 1, rows do
			local y = (row - 1) * 4 + 2
			for column = 1, columns do
				local px = x - hx + (column - 0.5) * step
				local door = row <= 2 and column == math.ceil(columns / 2)
				if not door then
					box(m, "Parede", px, y, z + hz - 1, step, 4, 2, tint, material)
				end
				box(m, "Parede", px, y, z - hz + 1, step, 4, 2, tint, material)
			end
			for _, side in { -hx + 1, hx - 1 } do
				box(m, "Parede", x + side, y, z, 2, 4, depth - 4, tint, material)
			end
		end
		-- telhado em degraus coberto de neve
		local top = rows * 4
		local reach, level = hz + 2, 0
		while reach > 0 do
			local y = top + level * 2 + 1
			local strip = math.min(4, reach)
			for column = 1, columns do
				local px = x - hx + (column - 0.5) * step
				if reach <= 4 then
					box(m, "Telhado", px, y, z, step, 2, reach * 2, SNOW, Enum.Material.Slate)
				else
					box(m, "Telhado", px, y, z - reach + strip / 2, step, 2, strip, SNOW, Enum.Material.Slate)
					box(m, "Telhado", px, y, z + reach - strip / 2, step, 2, strip, SNOW, Enum.Material.Slate)
				end
			end
			if reach <= 4 then
				break
			end
			reach -= 3.5
			level += 1
		end
		box(m, "Chamine", x + hx - 4, top + 6, z, 3, 8, 3, BRICK, Enum.Material.Brick)
	end

	local paints = { RED, BLUE, color(214, 150, 66), GREEN }
	local spots = {
		{ -140, 20 }, { -92, 20 }, { -44, 20 }, { 44, 20 }, { 92, 20 }, { 140, 20 },
		{ -140, 70 }, { -92, 70 }, { -44, 70 }, { 44, 70 }, { 92, 70 }, { 140, 70 },
		{ -120, 122 }, { -68, 122 }, { 68, 122 }, { 120, 122 },
	}
	for index, spot in spots do
		house(spot[1], spot[2], 24, 18, 3, paints[(index - 1) % #paints + 1], Enum.Material.WoodPlanks)
	end
	-- armazéns de tijolo junto à água
	for _, x in { -130, -60, 60, 130 } do
		house(x, -36, 48, 28, 4, BRICK, Enum.Material.Brick)
	end

	-- farol
	local lighthouse = model("Farol", structures)
	for level = 0, 11 do
		local side = 18 - level * 0.7
		local shade = if level % 4 < 2 then WHITE else RED
		for _, piece in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
			local wide = piece[1] == 0
			box(lighthouse, "Anel", piece[1] * (side / 2 - 1), level * 6 + 3, 122 + piece[2] * (side / 2 - 1) - 134,
				if wide then side else 2, 6, if wide then 2 else side - 4, shade, Enum.Material.Cobblestone)
		end
	end
	box(lighthouse, "Piso", 0, 73, -12, 16, 2, 16, DARK, Enum.Material.Slate)
	box(lighthouse, "Luz", 0, 78, -12, 7, 8, 7, color(255, 232, 150), Enum.Material.Neon)
	box(lighthouse, "Teto", 0, 84, -12, 12, 4, 12, RED, Enum.Material.Slate)

	-- píeres de madeira sobre o mar
	for _, x in { -110, -10, 100 } do
		local m = model("Pier", structures)
		for index = 0, 9 do
			local z = -73 - index * 8
			for _, dx in { -5, 5 } do
				box(m, "Estaca", x + dx, -8, z, 1.6, 16, 1.6, BARK, Enum.Material.Wood)
			end
			box(m, "Tabua", x, 0.6, z, 14, 1.2, 8, WOOD, Enum.Material.WoodPlanks)
		end
	end

	local function ship(x: number, z: number, tint: any)
		local m = model("Navio", structures)
		for index = -3, 3 do
			local px = x + index * 7
			local width = if math.abs(index) == 3 then 10 else 18
			box(m, "Casco", px, -3, z, 7, 6, width, tint, Enum.Material.Metal)
			box(m, "Convés", px, 0.6, z, 7, 1.2, width, WOOD, Enum.Material.WoodPlanks)
		end
		for level = 0, 2 do
			box(m, "Cabine", x - 14, 4 + level * 5.4, z, 12 - level * 2, 5.4, 12 - level * 2, WHITE, Enum.Material.Metal)
		end
		for level = 0, 4 do
			box(m, "Mastro", x + 7, 4.6 + level * 6.8, z, 1.4, 6.8, 1.4, BARK, Enum.Material.Wood)
		end
		box(m, "Vela", x + 7, 24, z + 1, 14, 16, 0.6, SNOW, Enum.Material.Fabric)
	end
	ship(-60, -112, color(86, 50, 44))
	ship(48, -130, color(46, 58, 86))

	-- guindastes e contêineres
	for _, x in { -30, 30 } do
		local m = model("Guindaste", structures)
		for level = 0, 8 do
			box(m, "Torre", x, 3 + level * 6, -58, 4, 6, 4, YELLOW, Enum.Material.Metal)
		end
		for index = -1, 5 do
			box(m, "Lanca", x, 56, -58 - index * 6, 3, 4, 6, YELLOW, Enum.Material.Metal)
		end
		box(m, "Peso", x, 55, -46, 7, 8, 8, DARK, Enum.Material.Concrete)
	end
	for index, spot in { { -176, -52 }, { -100, -62 }, { -20, -30 }, { 16, -34 }, { 95, -60 }, { 176, -50 } } do
		local m = model("Conteineres", structures)
		for level = 0, 1 + index % 2 do
			for _, dz in { -4, 4 } do
				box(m, "Conteiner", spot[1], 3.5 + level * 7, spot[2] + dz, 14, 7, 7,
					({ RED, BLUE, GREEN, YELLOW })[(index + level) % 4 + 1], Enum.Material.Metal)
			end
		end
	end

	for _ = 1, 46 do
		local x, z = roll(-184, 184), roll(94, 186)
		local free = math.abs(x) > 14 or math.abs(z - 160) > 14
		for _, spot in spots do
			free = free and (math.abs(x - spot[1]) > 18 or math.abs(z - spot[2]) > 16)
		end
		if free then
			local m = model("Arvore", structures)
			box(m, "Tronco", x, 3, z, 2, 6, 2, BARK, Enum.Material.Wood)
			for level = 0, 2 do
				local side = 10 - level * 3
				box(m, "Copa", x, 8 + level * 4, z, side, 4, side, if level == 2 then SNOW else color(52, 104, 90), Enum.Material.Grass)
			end
		end
	end
	save("assets/porto.rbxmx", map, structures)
end

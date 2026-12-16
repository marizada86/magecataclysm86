--!strict
-- Gera assets/map.rbxmx em peças reais (uso, nesta pasta: lune run tools/build-map [--force]).
-- Depois de editado no Studio, o arquivo é a fonte de verdade: não sobrescrever sem --force.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local MAP = "assets/map.rbxmx"
if fs.isFile(MAP) and not table.find(process.args, "--force") then
	error("assets/map.rbxmx já existe; use --force para sobrescrever edições manuais")
end

local random = 12345 -- sorteio fixo: o mapa sai igual a cada geração
local function roll(low: number, high: number): number
	random = (random * 48271) % 2147483647
	return low + random / 2147483647 * (high - low)
end

local color = Color3.fromRGB
local STONE, PLASTER, WOOD = color(150, 146, 140), color(226, 208, 172), color(122, 86, 56)
local RED, BLUE, GLASS = color(172, 66, 52), color(62, 90, 150), color(150, 196, 220)
local BARK, DARKSTONE, GOLD = color(104, 74, 50), color(100, 100, 108), color(232, 190, 90)
local LEAVES = { color(66, 132, 70), color(88, 150, 66), color(48, 110, 82), color(120, 142, 52) }
local CYAN = color(110, 230, 245)

local UP = CFrame.Angles(0, 0, math.rad(90)) -- cilindro em pé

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

local function at(x: number, y: number, z: number)
	return CFrame.new(x, y, z)
end

local map = model("Mapa", nil)

-- ── Terreno ───────────────────────────────────────────────────────────────
-- Blocos visíveis no editor; no Play viram Terrain e somem.
local ground = model("BlocosDeTerreno", map)

local function soil(name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, material: any, tint: any)
	part(ground, name, Vector3.new(x1 - x0, y1 - y0, z1 - z0), at((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), tint, material)
end

local DIRT, GRASS = color(110, 88, 62), color(96, 140, 72)
-- o desfiladeiro é o vão entre x = 150 e x = 210
for _, side in { { -384, 150, "Oeste" }, { 210, 384, "Leste" } } do
	soil("Terra" .. side[3], side[1], side[2], -56, -4, -384, 384, Enum.Material.Ground, DIRT)
	soil("Grama" .. side[3], side[1], side[2], -4, 0, -384, 384, Enum.Material.Grass, GRASS)
end
soil("FundoDoDesfiladeiro", 150, 210, -56, -32, -384, 384, Enum.Material.Rock, DARKSTONE)

local function disc(name: string, x: number, y0: number, y1: number, z: number, radius: number, material: any, tint: any)
	part(ground, name, Vector3.new(y1 - y0, radius * 2, radius * 2), at(x, (y0 + y1) / 2, z) * UP, tint, material, { Shape = Enum.PartType.Cylinder })
end

disc("MorroDoCastelo", -210, -4, 16, -110, 95, Enum.Material.Grass, GRASS)
disc("SubidaDoCastelo", -210, -4, 8, -110, 112, Enum.Material.Grass, GRASS)

local MOUNTAIN_X, MOUNTAIN_Z = 40, -255
local tiers = { { 0, 22, 112 }, { 22, 44, 86 }, { 44, 66, 62 }, { 66, 88, 40 }, { 88, 108, 20 } }
for index, tier in tiers do
	local snow = index >= 4
	disc("Montanha", MOUNTAIN_X, tier[1] - 4, tier[2], MOUNTAIN_Z, tier[3],
		if snow then Enum.Material.Snow else Enum.Material.Rock,
		if snow then color(236, 242, 248) else DARKSTONE)
end

local spawnLocation = Instance.new("SpawnLocation")
spawnLocation.Name = "Spawn"
spawnLocation.Size = Vector3.new(12, 0.4, 12)
spawnLocation.CFrame = at(0, 0.2, 200)
spawnLocation.Color = CYAN
spawnLocation.Material = Enum.Material.Neon
spawnLocation.Anchored = true
spawnLocation.CanCollide = false
spawnLocation.Transparency = 1 -- uma placa visível ficaria flutuando sobre as crateras
spawnLocation.Duration = 0
spawnLocation.Parent = map

-- ── Construções ───────────────────────────────────────────────────────────
local structures = model("Estruturas", map)

-- parede de blocos de a até b (no eixo X ou Z), começando na altura base
local function wall(m: any, x0: number, z0: number, x1: number, z1: number, base: number, rows: number, blockLength: number,
	height: number, thickness: number, tint: any, material: any, skip: ((column: number, row: number, columns: number) -> boolean)?)
	local alongX = math.abs(x1 - x0) >= math.abs(z1 - z0)
	local length = if alongX then x1 - x0 else z1 - z0
	local columns = math.max(1, math.floor(math.abs(length) / blockLength + 0.5))
	local step = length / columns
	for row = 1, rows do
		for column = 1, columns do
			if skip and skip(column, row, columns) then
				continue
			end
			local t = (column - 0.5) * step
			local size = if alongX
				then Vector3.new(math.abs(step), height, thickness)
				else Vector3.new(thickness, height, math.abs(step))
			part(m, "Parede", size, at(if alongX then x0 + t else x0, base + (row - 0.5) * height, if alongX then z0 else z0 + t), tint, material)
		end
	end
end

local function house(name: string, x: number, z: number, width: number, depth: number, rows: number, roof: any, base: number?)
	local m = model(name, structures)
	local ground0 = base or 0
	local hx, hz = width / 2, depth / 2
	local function openings(door: boolean)
		return function(column: number, row: number, columns: number): boolean
			local middle = math.floor((columns + 1) / 2)
			if door and column == middle and row <= 2 then
				return true
			end
			return row == 2 and (column == 2 or column == columns - 1) and columns > 3
		end
	end
	wall(m, x - hx, z + hz, x + hx, z + hz, ground0, rows, 6, 4, 2, PLASTER, Enum.Material.Sand, openings(true))
	wall(m, x - hx, z - hz, x + hx, z - hz, ground0, rows, 6, 4, 2, PLASTER, Enum.Material.Sand, openings(false))
	wall(m, x - hx, z - hz + 1, x - hx, z + hz - 1, ground0, rows, 6, 4, 2, PLASTER, Enum.Material.Sand, nil)
	wall(m, x + hx, z - hz + 1, x + hx, z + hz - 1, ground0, rows, 6, 4, 2, PLASTER, Enum.Material.Sand, nil)
	for _, cx in { -hx, hx } do
		for _, cz in { -hz, hz } do
			part(m, "Pilar", Vector3.new(2.4, rows * 4, 2.4), at(x + cx, ground0 + rows * 2, z + cz), WOOD, Enum.Material.Wood)
		end
	end
	-- telhado em degraus: tiras ao longo de x, subindo em direção ao meio
	local top = ground0 + rows * 4
	local level = 0
	local reach = hz + 3
	local columns = math.ceil((width + 4) / 8)
	local segment = (width + 4) / columns
	while reach > 0 do
		local y = top + level * 2 + 1
		local strip = math.min(4, reach)
		for column = 1, columns do
			local px = x - hx - 2 + (column - 0.5) * segment
			if reach <= 4 then
				part(m, "Telhado", Vector3.new(segment, 2, reach * 2), at(px, y, z), roof, Enum.Material.Slate)
			else
				part(m, "Telhado", Vector3.new(segment, 2, strip), at(px, y, z - reach + strip / 2), roof, Enum.Material.Slate)
				part(m, "Telhado", Vector3.new(segment, 2, strip), at(px, y, z + reach - strip / 2), roof, Enum.Material.Slate)
			end
		end
		if reach <= 4 then
			break
		end
		reach -= 3.5
		level += 1
	end
end

local function tree(x: number, z: number, base: number, scale: number, parent: any)
	local m = model("Arvore", parent)
	local leaf = LEAVES[math.floor(roll(1, 4.999))]
	for level = 0, 2 do
		part(m, "Tronco", Vector3.new(2.4, 4, 2.4) * scale, at(x, base + (2 + level * 4) * scale, z), BARK, Enum.Material.Wood)
	end
	for _, offset in { { 0, 13, 0, 9 }, { 3.5, 11, 1, 6 }, { -3, 11.5, -2, 6 }, { 0, 17, 0, 6 } } do
		part(m, "Copa", Vector3.new(offset[4], 4, offset[4]) * scale,
			at(x + offset[1] * scale, base + offset[2] * scale, z + offset[3] * scale), leaf, Enum.Material.Grass)
	end
end

-- Vila
house("Casa", 0, 0, 30, 24, 4, RED)
local village = {
	{ -62, -30, 24, 18, 3, BLUE }, { 58, -28, 24, 18, 3, RED }, { -66, 40, 24, 18, 3, RED },
	{ 66, 44, 30, 18, 3, BLUE }, { -4, -68, 36, 18, 3, BLUE }, { 62, 108, 18, 18, 3, RED },
	{ -60, 112, 24, 18, 3, BLUE }, { 108, -70, 18, 18, 4, RED }, { -104, 64, 18, 18, 3, RED },
	{ 112, 96, 24, 18, 3, BLUE },
}
for index, spot in village do
	house("Casa" .. index, spot[1], spot[2], spot[3], spot[4], spot[5], spot[6])
end

local well = model("Poco", structures)
for index = 0, 9 do
	local angle = index / 10 * math.pi * 2
	for row = 0, 1 do
		part(well, "Pedra", Vector3.new(3.4, 2, 1.6), at(math.cos(angle) * 5, 1 + row * 2, 48 + math.sin(angle) * 5) * CFrame.Angles(0, -angle + math.pi / 2, 0), STONE, Enum.Material.Cobblestone)
	end
end

for index, spot in { { -28, 52 }, { 28, 54 }, { -30, 80 }, { 30, 82 } } do
	local m = model("Barraca", structures)
	for _, dx in { -5, 5 } do
		for _, dz in { -3, 3 } do
			part(m, "Poste", Vector3.new(0.8, 8, 0.8), at(spot[1] + dx, 4, spot[2] + dz), WOOD, Enum.Material.Wood)
		end
	end
	part(m, "Balcao", Vector3.new(10, 1, 2), at(spot[1], 3, spot[2] + 3), WOOD, Enum.Material.Wood)
	for stripe = 0, 3 do
		part(m, "Toldo", Vector3.new(3, 0.8, 8), at(spot[1] - 4.5 + stripe * 3, 8.4, spot[2]),
			if stripe % 2 == 0 then (if index % 2 == 0 then RED else BLUE) else PLASTER, Enum.Material.Fabric)
	end
end

-- Castelo, no alto do morro
local CX, CZ, TOP = -210, -110, 16
local function tower(name: string, x: number, z: number, size: number, rows: number)
	local m = model(name, structures)
	local h = size / 2
	wall(m, x - h, z - h, x + h, z - h, TOP, rows, size / 2, 5, 3, STONE, Enum.Material.Cobblestone, nil)
	wall(m, x - h, z + h, x + h, z + h, TOP, rows, size / 2, 5, 3, STONE, Enum.Material.Cobblestone, nil)
	wall(m, x - h, z - h + 1.5, x - h, z + h - 1.5, TOP, rows, size / 2, 5, 3, STONE, Enum.Material.Cobblestone, nil)
	wall(m, x + h, z - h + 1.5, x + h, z + h - 1.5, TOP, rows, size / 2, 5, 3, STONE, Enum.Material.Cobblestone, nil)
	local top = TOP + rows * 5
	part(m, "Piso", Vector3.new(size + 4, 2, size + 4), at(x, top + 1, z), DARKSTONE, Enum.Material.Slate)
	for level = 0, 3 do
		local side = size + 2 - level * (size + 2) / 4
		part(m, "Telhado", Vector3.new(side, 4, side), at(x, top + 4 + level * 4, z), BLUE, Enum.Material.Slate)
	end
	part(m, "Mastro", Vector3.new(0.6, 10, 0.6), at(x, top + 23, z), WOOD, Enum.Material.Wood)
	part(m, "Bandeira", Vector3.new(7, 4, 0.4), at(x + 3.8, top + 26, z), RED, Enum.Material.Fabric)
end

for index, corner in { { -54, -54 }, { 54, -54 }, { -54, 54 }, { 54, 54 } } do
	tower("Torre" .. index, CX + corner[1], CZ + corner[2], 18, 7)
end
tower("TorreCentral", CX, CZ - 10, 30, 10)

local function rampart(name: string, x0: number, z0: number, x1: number, z1: number, gate: boolean)
	local m = model(name, structures)
	wall(m, x0, z0, x1, z1, TOP, 4, 8, 5, 4, STONE, Enum.Material.Cobblestone, if gate
		then function(column: number, row: number, columns: number): boolean
			return row <= 3 and math.abs(column - (columns + 1) / 2) < 1.6
		end
		else nil)
	wall(m, x0, z0, x1, z1, TOP + 20, 1, 8, 3, 4, DARKSTONE, Enum.Material.Cobblestone, function(column: number): boolean
		return column % 2 == 0
	end)
end

rampart("MuralhaNorte", CX - 45, CZ - 54, CX + 45, CZ - 54, false)
rampart("MuralhaSul", CX - 45, CZ + 54, CX + 45, CZ + 54, true)
rampart("MuralhaOeste", CX - 54, CZ - 45, CX - 54, CZ + 45, false)
rampart("MuralhaLeste", CX + 54, CZ - 45, CX + 54, CZ + 45, false)

-- Floresta, a sudoeste
local forest = model("Floresta", structures)
for row = 0, 8 do
	for column = 0, 9 do
		local x = -340 + column * 21 + roll(-6, 6)
		local z = 90 + row * 24 + roll(-7, 7)
		tree(x, z, 0, roll(0.85, 1.4), forest)
	end
end

-- árvores soltas
for _, spot in { { 40, 30 }, { 40, -52 }, { -40, 70 }, { -90, 10 }, { 100, 20 }, { 90, 140 }, { -96, 150 }, { 120, -130 }, { -100, -180 }, { 40, 150 } } do
	tree(spot[1], spot[2], 0, roll(0.9, 1.2), structures)
end

-- pinheiros nos degraus da montanha
for _, ring in { { 99, 22 }, { 74, 44 } } do
	for index = 0, 9 do
		local angle = index / 10 * math.pi * 2 + roll(-0.2, 0.2)
		tree(MOUNTAIN_X + math.cos(angle) * ring[1], MOUNTAIN_Z + math.sin(angle) * ring[1], ring[2], 0.8, structures)
	end
end

-- Ponte sobre o desfiladeiro
local bridge = model("Ponte", structures)
for _, x in { 160, 180, 200 } do
	for _, z in { 33, 47 } do
		for level = 0, 4 do
			part(bridge, "Pilar", Vector3.new(5, 6.4, 5), at(x, -32 + 3.2 + level * 6.4, z), STONE, Enum.Material.Cobblestone)
		end
	end
end
for column = 0, 11 do
	local x = 146 + 3 + column * 6
	for lane = 0, 2 do
		part(bridge, "Tabuleiro", Vector3.new(6, 2, 6), at(x, 1, 34 + lane * 6), WOOD, Enum.Material.WoodPlanks)
	end
	for _, z in { 31.5, 48.5 } do
		part(bridge, "Corrimao", Vector3.new(6, 4, 1), at(x, 4, z), BARK, Enum.Material.Wood)
	end
end
for _, x in { 144, 216 } do
	local m = model("PortalDaPonte", structures)
	for _, z in { 30, 50 } do
		for level = 0, 3 do
			part(m, "Pilar", Vector3.new(5, 6, 5), at(x, 3 + level * 6, z), STONE, Enum.Material.Brick)
		end
	end
	for index = 0, 4 do
		part(m, "Arco", Vector3.new(5, 4, 5), at(x, 26, 30 + index * 5), STONE, Enum.Material.Brick)
	end
end

-- margem leste
house("CasaLeste1", 262, -10, 30, 18, 3, RED)
house("CasaLeste2", 280, 70, 24, 18, 3, BLUE)
for index, spot in { { 250, 130 }, { 300, -110 } } do
	local m = model("Atalaia" .. index, structures)
	for level = 0, 8 do
		for _, dx in { -5, 5 } do
			for _, dz in { -5, 5 } do
				part(m, "Perna", Vector3.new(2, 5, 2), at(spot[1] + dx, 2.5 + level * 5, spot[2] + dz), WOOD, Enum.Material.Wood)
			end
		end
	end
	part(m, "Plataforma", Vector3.new(16, 2, 16), at(spot[1], 46, spot[2]), WOOD, Enum.Material.WoodPlanks)
	part(m, "Cabana", Vector3.new(10, 8, 10), at(spot[1], 51, spot[2]), PLASTER, Enum.Material.Sand)
	part(m, "Telhado", Vector3.new(14, 3, 14), at(spot[1], 56.5, spot[2]), RED, Enum.Material.Slate)
end
for index = 1, 26 do
	local x, z = 225 + roll(0, 140), -300 + index * 22 + roll(-8, 8)
	local scale = roll(0.9, 1.2)
	-- não nascer dentro das casas e atalaias da margem leste
	local free = true
	for _, spot in { { 262, -10 }, { 280, 70 }, { 250, 130 }, { 300, -110 } } do
		free = free and (math.abs(x - spot[1]) > 30 or math.abs(z - spot[2]) > 24)
	end
	if free then
		tree(x, z, 0, scale, structures)
	end
end

-- Praça do invocador
for index = 0, 7 do
	local m = model("PilarDaPraca", structures)
	local angle = index / 8 * math.pi * 2 + math.pi / 8
	local x, z = math.cos(angle) * 30, 200 + math.sin(angle) * 30
	for level = 0, 4 do
		part(m, "Pedra", Vector3.new(5, 4, 5), at(x, 2 + level * 4, z), STONE, Enum.Material.Marble)
	end
	part(m, "Cristal", Vector3.new(3, 5, 3), at(x, 22.5, z), CYAN, Enum.Material.Neon)
end

fs.writeDir("assets")
fs.writeFile(MAP, roblox.serializeModel({ map }, true))
local count = 0
for _, item in structures:GetDescendants() do
	if item:IsA("BasePart") then
		count += 1
	end
end
print(`{MAP} gerado com {count} peças destrutíveis`)

--!strict
-- Chão em Terrain: construção a partir dos blocos do mapa, cratera, queimado e reset.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Config = require(shared_:WaitForChild("Config"))
local Rules = require(shared_:WaitForChild("Rules"))

local terrain = workspace.Terrain
local RESOLUTION = 4
local half, minY, maxY = Config.Map.HalfSize, Config.Map.MinY, Config.Map.MaxY
local sea: { number }? = nil -- {x0, z0, x1, z1, nível}

local CHUNK = 96
local chunks: { [string]: { region: Region3int16, snapshot: TerrainRegion } } = {}
local dirty: { [string]: boolean } = {}
local dug: { Vector3 } = {} -- x, z e raio das crateras já abertas

local function chunkKey(i: number, j: number): string
	return `{i},{j}`
end

-- marca os pedaços que a caixa toca
local function mark(low: Vector3, high: Vector3)
	for i = math.floor((low.X + half) / CHUNK), math.floor((high.X + half) / CHUNK) do
		for j = math.floor((low.Z + half) / CHUNK), math.floor((high.Z + half) / CHUNK) do
			dirty[chunkKey(i, j)] = true
		end
	end
end

local function remember()
	local cells = CHUNK / RESOLUTION
	for i = 0, half * 2 / CHUNK - 1 do
		for j = 0, half * 2 / CHUNK - 1 do
			local x, z = -half / RESOLUTION + i * cells, -half / RESOLUTION + j * cells
			local region = Region3int16.new(
				Vector3int16.new(x, minY / RESOLUTION, z),
				Vector3int16.new(x + cells - 1, maxY / RESOLUTION - 1, z + cells - 1)
			)
			chunks[chunkKey(i, j)] = { region = region, snapshot = terrain:CopyRegion(region) }
		end
	end
end

-- o mar volta a ocupar o que foi cavado abaixo do nível dele
local function flood(low: Vector3, high: Vector3)
	if not sea then
		return
	end
	local from = Vector3.new(math.max(low.X, sea[1]), math.max(low.Y, minY), math.max(low.Z, sea[2]))
	local to = Vector3.new(math.min(high.X, sea[3]), math.min(high.Y, sea[5]), math.min(high.Z, sea[4]))
	if from.X < to.X and from.Y < to.Y and from.Z < to.Z then
		terrain:ReplaceMaterial(Region3.new(from, to):ExpandToGrid(RESOLUTION), RESOLUTION, Enum.Material.Air, Enum.Material.Water)
	end
end

local Ground = {}

function Ground.half(): number
	return half
end

-- troca o chão inteiro: os blocos da cidade viram Terrain e somem
function Ground.build(blocks: Instance, size: number, water: { number }?)
	terrain:Clear()
	half, sea = size, water
	table.clear(chunks)
	table.clear(dirty)
	table.clear(dug)
	-- de baixo para cima, para a grama ficar por cima da terra
	local list = blocks:GetChildren()
	table.sort(list, function(a, b)
		return (a :: BasePart).Position.Y < (b :: BasePart).Position.Y
	end)
	for _, block in list do
		if not block:IsA("Part") then
			continue
		end
		if block.Shape == Enum.PartType.Cylinder then
			-- o eixo do cilindro é o X na peça e o Y no Terrain
			terrain:FillCylinder(block.CFrame * CFrame.Angles(0, 0, math.rad(-90)), block.Size.X, block.Size.Y / 2, block.Material)
		elseif block.Shape == Enum.PartType.Ball then
			terrain:FillBall(block.Position, block.Size.X / 2, block.Material)
		else
			terrain:FillBlock(block.CFrame, block.Size, block.Material)
		end
	end
	blocks:Destroy()
	remember()
end

-- Altura do chão sob o alvo: mirar num telhado não abre cratera no ar.
-- O piso de -40 impede que meteoros repetidos furem o fundo do mapa.
function Ground.surface(target: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { terrain }
	local hit = workspace:Raycast(Vector3.new(target.X, maxY, target.Z), Vector3.new(0, minY - maxY, 0), params)
	local height = if hit then hit.Position.Y else 0
	return Vector3.new(target.X, math.max(height, -40), target.Z)
end

function Ground.reset()
	for key in dirty do
		local chunk = chunks[key]
		if chunk then
			terrain:PasteRegion(chunk.snapshot, chunk.region.Min, true)
		end
	end
	table.clear(dirty)
	table.clear(dug)
end

-- Repinta as camadas expostas de cada coluna na caixa; classify devolve o material ou nil.
local function paint(low: Vector3, high: Vector3, classify: (x: number, z: number) -> string?)
	local from = Vector3.new(math.max(low.X, -half), math.max(low.Y, minY), math.max(low.Z, -half))
	local to = Vector3.new(math.min(high.X, half), math.min(high.Y, maxY), math.min(high.Z, half))
	if from.X >= to.X or from.Y >= to.Y or from.Z >= to.Z then
		return
	end
	local area = Region3.new(from, to):ExpandToGrid(RESOLUTION)
	local materials, occupancy = terrain:ReadVoxels(area, RESOLUTION)
	local corner = area.CFrame.Position - area.Size / 2
	local size = materials.Size
	for x = 1, size.X do
		for z = 1, size.Z do
			local name = classify(corner.X + (x - 0.5) * RESOLUTION, corner.Z + (z - 0.5) * RESOLUTION)
			if not name then
				continue
			end
			local painted = 0
			for y = size.Y, 1, -1 do
				if
					occupancy[x][y][z] > 0
					and materials[x][y][z] ~= Enum.Material.Air
					and materials[x][y][z] ~= Enum.Material.Water
				then
					materials[x][y][z] = (Enum.Material :: any)[name]
					painted += 1
					if painted == 2 then
						break
					end
				end
			end
		end
	end
	terrain:WriteVoxels(area, RESOLUTION, materials, occupancy)
end

local function burn(center: Vector3, radius: number)
	local random = Random.new()
	local reach = Vector3.new(radius * 1.45, 28, radius * 1.45)
	paint(center - reach, center + reach, function(x, z)
		local distance = Vector2.new(x - center.X, z - center.Z).Magnitude
		return Rules.burnMaterial(distance, radius, random:NextNumber())
	end)
end

-- Fenda reta de a até b seguindo o relevo. As alturas são lidas antes de cavar.
function Ground.trench(a: Vector3, b: Vector3, width: number, depth: number, material: string?)
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = flat.Magnitude
	if length < 1 then
		return
	end
	local along = flat.Unit
	local count = math.ceil(length / 8)
	local step = length / count
	local segments: { Vector3 } = {}
	for index = 1, count do
		local middle = a + along * ((index - 0.5) * step)
		if math.abs(middle.X) < half and math.abs(middle.Z) < half then
			table.insert(segments, Ground.surface(middle))
		end
	end
	for _, middle in segments do
		local position = middle + Vector3.new(0, (6 - depth) / 2, 0)
		terrain:FillBlock(CFrame.lookAt(position, position + along), Vector3.new(width, depth + 6, step + 1), Enum.Material.Air)
	end
	local edge = width / 2 + 5
	local margin = Vector3.new(edge, depth + 12, edge)
	mark(a:Min(b) - margin, a:Max(b) + margin)
	flood(a:Min(b) - margin, a:Max(b) + margin)
	paint(a:Min(b) - margin, a:Max(b) + margin, function(x, z)
		return if Rules.segmentDistance(x, z, a.X, a.Z, b.X, b.Z) < edge then (material or "Basalt") else nil
	end)
end

-- Túnel reto e horizontal: atravessa o que estiver na altura do feixe.
function Ground.bore(a: Vector3, b: Vector3, radius: number)
	local way = (b - a).Unit
	local center = (a + b) / 2 - Vector3.new(0, 1, 0)
	-- o eixo do cilindro é o Y do CFrame
	local frame = CFrame.lookAt(center, center + way) * CFrame.Angles(math.rad(90), 0, 0)
	terrain:FillCylinder(frame, (b - a).Magnitude, radius, Enum.Material.Air)
	local edge = radius + 4
	local margin = Vector3.new(edge, radius + 6, edge)
	mark(a:Min(b) - margin, a:Max(b) + margin)
	flood(a:Min(b) - margin, a:Max(b) + margin)
	-- só o piso do túnel
	paint(a:Min(b) - margin, a:Max(b) + Vector3.new(edge, 0, edge), function(x, z)
		return if Rules.segmentDistance(x, z, a.X, a.Z, b.X, b.Z) < edge then "CrackedLava" else nil
	end)
end

-- chão já cavado não recebe borda, senão a terra empilha golpe após golpe
local function untouched(x: number, z: number, reach: number): boolean
	for _, hole in dug do
		if Vector2.new(x - hole.X, z - hole.Y).Magnitude < hole.Z + reach then
			return false
		end
	end
	return true
end

function Ground.crater(center: Vector3, radius: number, depth: number, rim: boolean?)
	local sphere, height = Rules.craterSphere(radius, depth)
	local margin = Vector3.one * (sphere + height + 12)
	mark(center - margin, center + margin)
	terrain:FillBall(center + Vector3.new(0, height, 0), sphere, Enum.Material.Air)
	-- borda elevada
	local random = Random.new()
	local segments = 22
	-- borda proporcional: a do raio é pequena
	local scale = math.clamp(radius / 36, 0.45, 1)
	for index = 1, if rim then segments else 0 do
		local angle = index / segments * math.pi * 2 + random:NextNumber(-0.1, 0.1)
		local position = center + Vector3.new(math.cos(angle) * (radius + 3), -2 * scale, math.sin(angle) * (radius + 3))
		if math.abs(position.X) < half - 8 and math.abs(position.Z) < half - 8 and untouched(position.X, position.Z, 6) then
			terrain:FillBall(position, random:NextNumber(5, 7.5) * scale, Enum.Material.Ground)
		end
	end
	table.insert(dug, Vector3.new(center.X, center.Z, radius))
	burn(center, radius)
	flood(center - margin, center + margin)
end

return Ground

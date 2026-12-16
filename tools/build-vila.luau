--!strict
-- Gera assets/vila.rbxmx como recorte da vila de assets/map.rbxmx
-- (uso: lune run tools/build-vila [--force]). Depois de editada no Studio, é a fonte de verdade.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local PATH = "assets/vila.rbxmx"
if fs.isFile(PATH) and not table.find(process.args, "--force") then
	error("assets/vila.rbxmx já existe; use --force para sobrescrever edições manuais")
end

local source = roblox.deserializeModel(fs.readFile("assets/map.rbxmx"))[1]

local function model(name: string, parent: any)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local map = model("Mapa", nil)
local ground = model("BlocosDeTerreno", map)
local function soil(name: string, y0: number, y1: number, material: any, tint: any)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(384, y1 - y0, 384)
	p.CFrame = CFrame.new(0, (y0 + y1) / 2, 0)
	p.Material = material
	p.Color = tint
	p.Anchored = true
	p.Parent = ground
end
soil("Terra", -56, -4, Enum.Material.Ground, Color3.fromRGB(110, 88, 62))
soil("Grama", -4, 0, Enum.Material.Grass, Color3.fromRGB(96, 140, 72))

local spawnLocation = source:FindFirstChild("Spawn"):Clone()
spawnLocation.CFrame = CFrame.new(0, 0.2, 108)
spawnLocation.Parent = map

local structures = model("Estruturas", map)
local count = { buildings = 0, trees = 0 }
local function inside(item: any): boolean
	for _, part in item:GetDescendants() do
		if part:IsA("BasePart") then
			local p = part.CFrame.Position
			if math.abs(p.X) > 90 or p.Z < -84 or p.Z > 92 then
				return false
			end
		end
	end
	return true
end
for _, child in source:FindFirstChild("Estruturas"):GetChildren() do
	if child.Name ~= "Floresta" and inside(child) then
		child:Clone().Parent = structures
		local key = if child.Name == "Arvore" then "trees" else "buildings"
		count[key] += 1
	end
end
local parts = 0
for _, item in structures:GetDescendants() do
	if item:IsA("BasePart") and item.Parent.Name ~= "Arvore" then
		parts += 1
	end
end

fs.writeFile(PATH, roblox.serializeModel({ map }, true))
print(`{PATH}: {count.buildings} construções ({parts} peças que contam), {count.trees} árvores`)

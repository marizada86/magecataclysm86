--!strict
-- Gera assets/sword.rbxmx (uso: lune run tools/build-sword [--force]). Depois de editada no Studio, é a fonte de verdade.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local PATH = "assets/sword.rbxmx"
if fs.isFile(PATH) and not table.find(process.args, "--force") then
	error("assets/sword.rbxmx já existe; use --force para sobrescrever edições manuais")
end

local model = Instance.new("Model")
model.Name = "EspadaMagica"

local function part(name: string, size: any, y: number, color: any, material: any)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(0, y, 0)
	p.Color = color
	p.Material = material
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = model
	return p
end

-- o punho é a peça que vai na mão; a lâmina aponta para +Y
model.PrimaryPart = part("Punho", Vector3.new(0.35, 1.2, 0.35), 0, Color3.fromRGB(70, 44, 90), Enum.Material.Fabric)
part("Guarda", Vector3.new(0.5, 0.3, 1.8), 0.75, Color3.fromRGB(240, 196, 90), Enum.Material.Metal)
part("Lamina", Vector3.new(0.2, 4.6, 0.7), 3.2, Color3.fromRGB(80, 240, 255), Enum.Material.Neon)
part("Fio", Vector3.new(0.3, 3.8, 0.2), 3.2, Color3.fromRGB(255, 90, 220), Enum.Material.Neon)

fs.writeDir("assets")
fs.writeFile(PATH, roblox.serializeModel({ model }, true))
print(`{PATH} gerado`)

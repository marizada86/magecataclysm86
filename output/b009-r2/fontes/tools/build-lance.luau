--!strict
-- Gera assets/lance.rbxmx (uso: lune run tools/build-lance [--force]). Depois de editada no Studio, é a fonte de verdade.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local PATH = "assets/lance.rbxmx"
if fs.isFile(PATH) and not table.find(process.args, "--force") then
	error("assets/lance.rbxmx já existe; use --force para sobrescrever edições manuais")
end

local model = Instance.new("Model")
model.Name = "LancaDoFim"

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

-- o punho vai na mão; a ponta aponta para +Y
model.PrimaryPart = part("Punho", Vector3.new(0.35, 1.4, 0.35), 0, Color3.fromRGB(70, 44, 90), Enum.Material.Fabric)
part("Haste", Vector3.new(0.3, 6, 0.3), 1.4, Color3.fromRGB(240, 196, 90), Enum.Material.Metal)
part("Coroa", Vector3.new(1.4, 0.35, 1.4), 4.4, Color3.fromRGB(240, 196, 90), Enum.Material.Metal)
part("Ponta", Vector3.new(0.7, 2, 0.7), 5.5, Color3.fromRGB(255, 225, 130), Enum.Material.Neon)

fs.writeDir("assets")
fs.writeFile(PATH, roblox.serializeModel({ model }, true))
print(`{PATH} gerado`)

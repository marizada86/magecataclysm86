--!strict
-- Gera os cajados em assets/ (uso: lune run tools/build-staff [--force]). Depois de editados no Studio, são a fonte de verdade.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Instance, Vector3, CFrame, Color3, Enum =
	roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local force = table.find(process.args, "--force") ~= nil

local function build(path: string, name: string, tip: any, grip: any, wood: any)
	if fs.isFile(path) and not force then
		print(`{path} já existe; mantido (--force sobrescreve)`)
		return
	end
	local model = Instance.new("Model")
	model.Name = name

local function part(name: string, size: any, y: number, color: any, material: any, ball: boolean?)
	local p = Instance.new("Part")
	p.Name = name
	if ball then
		p.Shape = Enum.PartType.Ball
	end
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

	-- o punho vai na mão; "Ponta" é de onde a magia sai
	model.PrimaryPart = part("Punho", Vector3.new(0.35, 1.4, 0.35), 0, grip, Enum.Material.Fabric)
	part("Haste", Vector3.new(0.3, 4.4, 0.3), 1.2, wood, Enum.Material.Wood)
	part("Garra", Vector3.new(0.8, 0.3, 0.8), 3.4, Color3.fromRGB(240, 196, 90), Enum.Material.Metal)
	part("Ponta", Vector3.new(1, 1, 1), 4.1, tip, Enum.Material.Neon, true)

	fs.writeFile(path, roblox.serializeModel({ model }, true))
	print(`{path} gerado`)
end

local rgb = Color3.fromRGB
build("assets/staff-fire.rbxmx", "CajadoDoFogo", rgb(255, 130, 36), rgb(90, 56, 36), rgb(104, 74, 50))
build("assets/staff-bolt.rbxmx", "CajadoDoRaio", rgb(150, 205, 255), rgb(40, 52, 96), rgb(70, 72, 90))
build("assets/staff-meteor.rbxmx", "CajadoDoMeteoro", rgb(255, 70, 40), rgb(60, 20, 20), rgb(58, 40, 40))
build("assets/staff-wind.rbxmx", "CajadoDoVento", rgb(190, 255, 225), rgb(40, 90, 78), rgb(150, 132, 100))

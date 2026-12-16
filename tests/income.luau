--!strict
-- B-001: quanto cada cidade pode pagar. Uso, nesta pasta: lune run tests/income
-- A renda é a resistência destruída (Structures.dealt); o teto de uma cidade é a soma
-- da resistência das peças que contam (tudo, menos "Arvore"). A meta é 80% das construções.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Rules = require("../src/shared/Rules")
local Config = require("../src/shared/Config")
local Shop = require("../src/shared/Shop")
local Run = require("../src/shared/Run")

local FILES = { vila = "vila", reino = "map", moderna = "moderna", porto = "porto" }

local function measure(id: string)
	local model = roblox.deserializeModel(fs.readFile(`assets/{FILES[id]}.rbxmx`))[1]
	local folder = model:FindFirstChild("Estruturas") :: any
	if not folder then
		for _, child in model:GetChildren() do
			if child.Name == "Estruturas" then
				folder = child
			end
		end
	end
	assert(folder, `sem pasta Estruturas em {id}`)
	local list = {}
	for _, child in folder:GetChildren() do
		if child:FindFirstChildOfClass("Model") then
			for _, inner in child:GetChildren() do
				table.insert(list, inner)
			end
		else
			table.insert(list, child)
		end
	end
	local pieces, resistance, structures = 0, 0, 0
	for _, child in list do
		if child.Name ~= "Arvore" then
			structures += 1
			for _, item in child:GetDescendants() do
				if item:IsA("BasePart") then
					pieces += 1
					resistance += Rules.resistance(item.Material.Name)
				end
			end
		end
	end
	return { structures = structures, pieces = pieces, resistance = resistance }
end

local city = {}
for _, id in Run.Phases do
	city[id] = measure(id)
end

-- custos do catálogo
local weapons, upgrades, movement = 0, 0, 0
for _, item in Shop.Weapons do
	weapons += item.price
	local per = 0
	for level = 1, Shop.MaxLevel - 1 do
		per += Shop.upgradeCost(item.id, level)
	end
	upgrades += per * #Shop.Attributes
end
for _, item in Shop.Movement do
	movement += item.price
	for level = 1, Shop.MaxLevel - 1 do
		movement += math.floor(Shop.UpgradeCost[level]) * #item.attributes
	end
end
print(`catálogo: armas {weapons} · upgrades de armas {upgrades} · movimento {movement} · total {weapons + upgrades + movement}`)

print("cidade   estruturas  peças  resistência  renda a 100%  renda a 80% + bônus(3★)")
local cumulative = 0
local bonus = Shop.FinishBonus + Shop.StarBonus * 3
for _, id in Run.Phases do
	local data = city[id]
	local at80 = math.floor(data.resistance * Config.Round.Goal / 100)
	cumulative += at80 + bonus
	print(`{id}  {data.structures}  {data.pieces}  {data.resistance}  {data.resistance}  {at80 + bonus}  (acumulado {cumulative})`)
end

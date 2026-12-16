--!strict
-- Uso, nesta pasta: lune run tests/cities
-- Confere cada cidade e simula rodadas para calibrar as estrelas (serviços simulados).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local Rules = require("../src/shared/Rules")
local Config = require("../src/shared/Config")
local Stats = require("../src/shared/WeaponStats")
local Cities = require("../src/shared/Cities")

local FILES = { vila = "vila", reino = "map", moderna = "moderna", porto = "porto" }

local random = {
	new = function()
		local source = {}
		function source:NextNumber(low: number?, high: number?): number
			local a, b = low or 0, high or 1
			return a + math.random() * (b - a)
		end
		return source
	end,
}

local failures = 0
local function check(ok: boolean, message: string)
	print((if ok then "ok   " else "FALHA") .. " " .. message)
	if not ok then
		failures += 1
	end
end

local function load(id: string)
	local Structures = luau.load(fs.readFile("src/server/Structures.luau"), {
		debugName = "Structures",
		environment = {
			game = {
				GetService = function()
					return {
						WaitForChild = function()
							return { WaitForChild = function() return "Rules" end }
						end,
					}
				end,
			},
			require = function()
				return Rules
			end,
			Random = random,
			Vector3 = roblox.Vector3,
			Vector2 = roblox.Vector2,
			Color3 = roblox.Color3,
		},
	})()
	local map = roblox.deserializeModel(fs.readFile(`assets/{(FILES :: any)[id]}.rbxmx`))[1]
	local folder = map:FindFirstChild("Estruturas") :: any
	local buildings = {}
	for _, item in folder:GetDescendants() do
		if item:IsA("BasePart") then
			item.Position = item.CFrame.Position
			if item.Parent.Name ~= "Arvore" then
				table.insert(buildings, item)
			end
		end
	end
	Structures.load(folder)
	return Structures, buildings, map
end

-- rodada só com bola de fogo ou só com meteoro, no nível dado; devolve segundos
local function play(id: string, weapon: string, level: number): number
	local Structures, buildings = load(id)
	local function stat(attribute: string): number
		return (Stats :: any)[weapon][attribute][level]
	end
	math.randomseed(1)
	local shots = 0
	while Structures.percent() < Config.Round.Goal and shots < 3000 do
		local standing = {}
		for _, part in buildings do
			if part.CanCollide ~= false then
				table.insert(standing, part)
			end
		end
		local target = standing[math.random(1, #standing)].Position
		local radius = stat("Radius")
		if weapon == "fire" then
			Structures.burst(target, radius, stat("Damage"), 50)
		else
			Structures.blast(target, radius, radius * 0.28, radius * 0.55, radius * 0.75, 95, stat("Damage"))
		end
		shots += 1
	end
	return math.round(shots * (stat("Cooldown") + 0.8))
end

for _, city in Cities.List do
	local Structures, buildings, map = load(city.id)
	local floating = #Structures.floating()
	check(floating == 0, `{city.name}: nenhuma peça solta ({floating})`)
	local outside = 0
	for _, part in buildings do
		if math.abs(part.Position.X) > city.half or math.abs(part.Position.Z) > city.half or part.Position.Y > Config.Map.MaxY then
			outside += 1
		end
	end
	check(outside == 0, `{city.name}: tudo dentro da área de mira ({outside} fora)`)
	check(map:FindFirstChild("Spawn") ~= nil, `{city.name}: tem ponto de nascimento`)
	print(
		`     {city.name}: {#buildings} peças · fogo 1: {play(city.id, "fire", 1)} s · fogo 3: {play(city.id, "fire", 3)} s · `
			.. `fogo 5: {play(city.id, "fire", 5)} s · meteoro 5: {play(city.id, "meteor", 5)} s`
	)
end

if failures > 0 then
	error(`{failures} falha(s)`)
end
print("tudo certo")

--!strict
-- Uso, nesta pasta: lune run tests/sim
-- Roda Structures.luau sobre o mapa real com serviços simulados (sem física nem Terrain).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local Rules = require("../src/shared/Rules")
local Config = require("../src/shared/Config")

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

local environment = {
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
}
local Structures = luau.load(fs.readFile("src/server/Structures.luau"), {
	debugName = "Structures",
	environment = environment,
})()

local failures = 0
local function check(ok: boolean, message: string)
	print((if ok then "ok   " else "FALHA") .. " " .. message)
	if not ok then
		failures += 1
	end
end

math.randomseed(7)
local map = roblox.deserializeModel(fs.readFile("assets/map.rbxmx"))[1]
local folder = map:FindFirstChild("Estruturas") :: any
-- o Lune não calcula Position a partir do CFrame
for _, item in folder:GetDescendants() do
	if item:IsA("BasePart") then
		item.Position = item.CFrame.Position
	end
end
Structures.load(folder)

local parts = {}
for _, item in folder:GetDescendants() do
	if item:IsA("BasePart") then
		table.insert(parts, item)
	end
end
local function hidden(): number
	local count = 0
	for _, part in parts do
		if part.CanCollide == false then
			count += 1
		end
	end
	return count
end

local M = Config.Meteor
local function blast(x: number, z: number)
	return Structures.blast(roblox.Vector3.new(x, 0, z), M.BlastRadius, M.VaporizeRadius, M.CraterRadius, M.CharRadius, M.Impulse)
end

-- longe de tudo: nada cai (prova que o mapa nasce todo apoiado)
local far = blast(-1000, -1000)
local floating = Structures.floating()
for index = 1, math.min(#floating, 6) do
	print("  sem apoio:", floating[index]:GetFullName(), floating[index].Position)
end
check(#floating == 0, `nenhuma peça solta no mapa ({#floating})`)
check(#far == 0 and hidden() == 0, `mapa nasce apoiado ({hidden()} peças caídas sem impacto)`)

local breaks = blast(0, 0)
check(hidden() > 200, `meteoro na casa esconde {hidden()} peças, {#breaks} viram destroço`)
check(Structures.percent() > 0 and Structures.percent() <= 100, `percentual {Structures.percent()}% confere`)

Structures.reset()
check(hidden() == 0 and Structures.percent() == 0, "reset devolve todas as peças")

local colors = {}
for index, part in parts do
	colors[index] = part.Color
end
for _ = 1, 10 do
	blast(math.random(-90, 90), math.random(-90, 90))
	Structures.reset()
end
local changed = 0
for index, part in parts do
	if part.Color ~= colors[index] or part:GetAttribute("Color0") ~= nil then
		changed += 1
	end
end
check(hidden() == 0 and changed == 0, "10 ciclos de impacto e reset sem resíduo")

Structures.reset()
local V3 = roblox.Vector3.new
local S = Config.Slash
local cut = Structures.slash(V3(0, 0, 80), V3(0, 0, -60), S.Charged.Width, S.Height, S.Charged.Impulse)
local share = hidden() / #parts
check(#cut > 20 and share > 0 and share < 0.3, `corte gigante parte construções sem apagar o vale ({hidden()} peças)`)

Structures.reset()
Structures.slash(V3(-140, 0, 60), V3(-140, 0, -20), S.Quick.Width, S.Height, S.Quick.Impulse)
check(hidden() == 0, "corte que passa entre as casas não quebra nada")

local chain = Structures.highest(V3(0, 0, 0), Config.Bolt.ChainRadius, Config.Bolt.ChainCount, 14)
local spaced = #chain == Config.Bolt.ChainCount
for i = 1, #chain do
	for j = i + 1, #chain do
		spaced = spaced and (chain[i] - chain[j]).Magnitude >= 14
	end
end
check(spaced, "raio escolhe três pontos altos separados")
Structures.reset()

Structures.reset()
Structures.beam(V3(0, 4, 60), V3(0, 4, -160), Config.Lance.Radius, Config.Lance.Impulse)
check(hidden() > 40 and hidden() / #parts < 0.4, `lança abre um corredor pela casa ({hidden()} peças)`)

Structures.reset()
local H = Config.Hurricane
local first = #Structures.vortex(V3(0, 0, 0), H.Radius, H.Lift)
for _ = 1, 8 do
	Structures.vortex(V3(0, 0, 0), H.Radius, H.Lift)
end
check(first > 0 and hidden() > first * 2, `furacão desmonta aos poucos ({first} peças no 1º passo, {hidden()} depois)`)
Structures.reset()

if failures > 0 then
	error(`{failures} falha(s)`)
end
print("tudo certo")

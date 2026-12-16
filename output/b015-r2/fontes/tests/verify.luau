--!strict
-- Uso, nesta pasta: lune run tests/verify <place.rbxlx>
-- Testa as regras puras e confere o place gerado. Não executa o jogo.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local Rules = require("../src/shared/Rules")

local failures = 0
local function check(ok: boolean, message: string)
	print((if ok then "ok   " else "FALHA") .. " " .. message)
	if not ok then
		failures += 1
	end
end

local sphere, height = Rules.craterSphere(36, 16)
check(math.abs(sphere - height - 16) < 1e-6, "cratera tem a profundidade pedida")
check(math.abs(math.sqrt(sphere ^ 2 - height ^ 2) - 36) < 1e-6, "cratera tem o raio pedido no nível do chão")

check(Rules.burnMaterial(0, 36, 0.9) == "Basalt", "centro queimado")
check(Rules.burnMaterial(0, 36, 0.1) == "CrackedLava", "centro com brasa")
check(Rules.burnMaterial(100, 36, 0) == nil, "longe fica intacto")

-- pilha 1-2-3 apoiada no chão pela peça 1
local chain = { { 2 }, { 1, 3 }, { 2 } }
local grounded = { true, false, false }
local all = Rules.supported(chain, { true, true, true }, grounded)
check(all[1] and all[2] and all[3], "pilha inteira fica de pé")
local cut = Rules.supported(chain, { true, false, true }, grounded)
check(cut[1] and not cut[3], "tirar o meio derruba o topo")

check(Rules.segmentDistance(5, 3, 0, 0, 10, 0) == 3, "distância ao meio do corte")
check(Rules.segmentDistance(-4, 3, 0, 0, 10, 0) == 5, "distância antes do começo do corte")
local crack = Rules.crack(0, 0, 0, 4, 8, function()
	return 0.5
end)
check(#crack == 5 and math.abs(crack[5][1] - 32) < 1e-6, "rachadura tem os segmentos pedidos")

check(math.abs(Rules.turn(0, 1, 0.2) - 0.2) < 1e-6, "giro do feixe é limitado")
check(math.abs(Rules.turn(3, -3, 1) - (math.pi * 2 - 3)) < 1e-6, "giro vai pelo caminho curto")

check(Rules.resistance("Wood") == 1 and Rules.resistance("Sand") == 2 and Rules.resistance("Brick") == 5, "resistência por material")
check(Rules.resistance("Concrete") == 4 and Rules.resistance("Glass") == 1, "prédios: concreto resiste, vidro não")
check(Rules.stars(100, 150, 270) == 3 and Rules.stars(200, 150, 270) == 2 and Rules.stars(400, 150, 270) == 1, "estrelas pelo tempo")

check(Rules.validTarget(0, 0, 0, 128, -48, 32), "alvo dentro do mapa")
check(not Rules.validTarget(500, 0, 0, 128, -48, 32), "alvo fora do mapa recusado")
check(not Rules.validTarget(0 / 0, 0, 0, 128, -48, 32), "alvo NaN recusado")

local path = process.args[1]
assert(path, "informe o place a verificar")
local place = roblox.deserializePlace(fs.readFile(path))
local map = place:GetService("Workspace"):FindFirstChild("Mapa")
check(map ~= nil, "mapa presente no place")
if map then
	check(map:FindFirstChild("Spawn") ~= nil, "spawn presente")
	check(map:FindFirstChild("BlocosDeTerreno") ~= nil, "blocos de terreno presentes")
	local count = 0
	for _, item in (map:FindFirstChild("Estruturas") :: any):GetDescendants() do
		if item:IsA("BasePart") then
			count += 1
		end
	end
	check(count > 200, `peças destrutíveis: {count}`)
end

local cities = place:GetService("ServerStorage"):FindFirstChild("Cidades")
for _, id in { "reino", "moderna", "porto" } do
	local city = cities and cities:FindFirstChild(id)
	check(city ~= nil and city:FindFirstChild("Spawn") ~= nil and city:FindFirstChild("Estruturas") ~= nil, `cidade {id} presente`)
end

local scripts = 0
for _, item in place:GetDescendants() do
	if item:IsA("LuaSourceContainer") then
		scripts += 1
		local ok, err = pcall(luau.compile, (item :: any).Source)
		check(ok, `compila {item.Name}` .. (if ok then "" else `: {err}`))
	end
end
check(scripts == 34, `scripts no place: {scripts}`)
local staff = place:GetService("ServerStorage"):FindFirstChild("Cajado")
check(staff ~= nil and staff:FindFirstChild("Ponta") ~= nil, "cajado presente no place")
local lance = place:GetService("ServerStorage"):FindFirstChild("Lanca")
check(lance ~= nil and lance:FindFirstChild("Punho") ~= nil, "lança presente no place")
local weapon = place:GetService("ServerStorage"):FindFirstChild("Armas")
check(weapon ~= nil and weapon:FindFirstChild("Punho") ~= nil, "espada presente no place")

if failures > 0 then
	error(`{failures} falha(s)`)
end
print("tudo certo")

--!strict
-- Uso, nesta pasta: lune run tests/shop
local Shop = require("../src/shared/Shop")

local failures = 0
local function check(ok: boolean, message: string)
	print((if ok then "ok   " else "FALHA") .. " " .. message)
	if not ok then
		failures += 1
	end
end

local profile = Shop.newProfile()
check(Shop.owns(profile, "fire") and #profile.weapons == 1, "começa só com o Cajado do Fogo")
check(not Shop.buyWeapon(profile, "bolt"), "sem dinheiro não compra")
profile.money = 100000
check(Shop.buyWeapon(profile, "hurricane") and profile.weapons[2] == "hurricane", "compra entra no slot 2")
check(Shop.buyWeapon(profile, "bolt") and profile.weapons[3] == "bolt", "a próxima entra no slot 3")
check(profile.money == 100000 - 2500, "preço descontado")
check(not Shop.buyWeapon(profile, "bolt"), "não compra duas vezes")
check(not Shop.buyWeapon(profile, 7), "pedido inválido é recusado")

local before = profile.money
for _ = 1, 4 do
	Shop.buyUpgrade(profile, "fire", "Damage")
end
check(Shop.level(profile, "fire", "Damage") == 5 and before - profile.money == 1350, "quatro upgrades até o nível 5")
check(not Shop.buyUpgrade(profile, "fire", "Damage"), "não passa do nível máximo")
check(not Shop.buyUpgrade(profile, "fire", "Money"), "atributo desconhecido é recusado")
local money = profile.money
check(Shop.buyUpgrade(profile, "bolt", "Radius") and money - profile.money == 112, "upgrade do raio custa mais")
check(not Shop.buyUpgrade(profile, "meteor", "Damage"), "não melhora arma que não tem")
check(not Shop.buyUpgrade(Shop.newProfile(), "fire", "Damage"), "upgrade exige dinheiro")

local restored = Shop.sanitize({
	money = 12.7,
	weapons = { "bolt", "bolt", "nada" },
	levels = { fire = { Damage = 99, Radius = 3 }, nada = {} },
})
check(restored.money == 12 and #restored.weapons == 2 and restored.weapons[1] == "fire", "dados salvos são conferidos")
check(Shop.level(restored, "fire", "Damage") == 5 and Shop.level(restored, "fire", "Radius") == 3, "níveis limitados")
check(Shop.sanitize("lixo").money == 0 and Shop.sanitize({ money = -5 }).money == 0, "dados ruins viram perfil novo")

local Movement = require("../src/shared/Movement")
local mover = Shop.newProfile()
check(Shop.hasItem(mover, "speed") and not Shop.hasItem(mover, "boots"), "começa só com a corrida")
check(not Shop.buyUpgrade(mover, "boots", "Jump"), "não melhora item que não tem")
mover.money = 5000
check(Shop.buyItem(mover, "boots") and Shop.buyItem(mover, "teleport") and mover.money == 2300, "compra botas e teleporte")
check(not Shop.buyItem(mover, "boots") and not Shop.buyItem(mover, "speed"), "não compra o que já tem")
check(Shop.buyUpgrade(mover, "speed", "Speed") and mover.money == 2210, "melhora a corrida")
check(not Shop.buyUpgrade(mover, "boots", "Damage") and not Shop.buyUpgrade(mover, "fire", "Jump"), "atributo do item certo")
check(#Shop.sanitize(mover).items == 2 and Shop.level(Shop.sanitize(mover), "speed", "Speed") == 2, "itens sobrevivem à limpeza")
local x, z = Movement.blink(0, 0, 300, 0, 45, 192)
check(x == 45 and z == 0, "teleporte respeita o alcance")
x, z = Movement.blink(180, -180, 250, -250, 135, 192)
check(x == 188 and z == -188, "teleporte não sai da área")

local locked = Shop.challengeProfile("meteor")
assert(locked)
check(#locked.weapons == 1 and locked.weapons[1] == "meteor", "desafio começa só com a arma escolhida")
locked.money = 100000
check(not Shop.buyWeapon(locked, "bolt"), "desafio não deixa comprar outra arma")
check(Shop.buyUpgrade(locked, "meteor", "Damage") and Shop.buyItem(locked, "boots"), "desafio compra upgrades e movimento")
check(not Shop.buyUpgrade(locked, "fire", "Damage"), "não melhora arma de fora do desafio")
check(Shop.challengeProfile("x") == nil, "arma inválida não abre desafio")

local Symbols = require("../src/shared/Symbols")
local drawings = {}
for _, item in Shop.Weapons do
	local symbol = Symbols.List[item.id]
	check(symbol ~= nil and #symbol.strokes >= 4, `{item.short} tem símbolo`)
	local text = ""
	for _, stroke in symbol.strokes do
		for _, value in stroke do
			check(math.abs(value) <= 1, "traço dentro do quadrado")
		end
		text ..= table.concat(stroke, ",") .. ";"
	end
	check(not drawings[text], "desenho não se repete")
	drawings[text] = true
end

local Ranking = require("../src/shared/Ranking")
local board = {}
check(Ranking.insert(board, 1, 5000) and Ranking.insert(board, 2, 3000), "tempos entram no quadro")
check(board[1].id == 2 and board[2].id == 1, "o menor tempo fica em cima")
check(not Ranking.insert(board, 2, 4000) and Ranking.insert(board, 1, 2000) and #board == 2, "um tempo por jogador, o melhor")
for id = 3, 20 do
	Ranking.insert(board, id, id * 100)
end
check(#board == 10 and not Ranking.insert(board, 99, 999999), "só os dez melhores")
check(Ranking.position({ [1] = 500, [2] = 300, [3] = 900 }, 1) == 2 and Ranking.position({}, 1) == nil, "posição do jogador no quadro")
check(Ranking.format(61234) == "1:01.2" and Ranking.format(59960) == "1:00.0", "tempo escrito")
check(Ranking.board("jogar", "vila") ~= Ranking.board("fire", "vila"), "modo e arma têm quadros separados")
check(not Ranking.tooFast(32, 1, 32) and Ranking.tooFast(120, 1, 32), "velocidade impossível é percebida")

local Run = require("../src/shared/Run")
local state = Run.new(Shop.newProfile())
local bootsRun = Run.new(Shop.newProfile())
bootsRun.profile.money = 5000
Shop.buyItem(bootsRun.profile, "boots")
Shop.buyUpgrade(bootsRun.profile, "boots", "Jump")
Run.finish(bootsRun, 10)
check(Shop.hasItem(bootsRun.profile, "boots") and Shop.level(bootsRun.profile, "boots", "Jump") == 2, "a bota e o nível ficam")
check(Run.city(state) == "vila" and #Run.Phases == 4, "a run começa na vila e tem quatro fases")
state.profile.money = 2000
Shop.buyWeapon(state.profile, "bolt")
Shop.buyUpgrade(state.profile, "bolt", "Damage")
check(not Run.advance(state), "não avança sem concluir a fase")
check(Run.finish(state, 100) and Shop.level(state.profile, "bolt", "Damage") == 2, "concluir a fase mantém os upgrades")
check(Shop.owns(state.profile, "bolt") and not Run.finish(state, 1), "a arma fica e a fase só conta uma vez")
Shop.buyUpgrade(state.profile, "bolt", "Radius")
check(Run.advance(state) and Run.city(state) == "porto", "a próxima fase é o porto")
check(Shop.level(state.profile, "bolt", "Radius") == 2 and Shop.level(state.profile, "bolt", "Damage") == 2, "o comprado na parada e o das fases anteriores valem na seguinte")
local saved = state.profile.money
Shop.buyWeapon(state.profile, "meteor")
state.profile.money += 999
local same = state.profile
check(Run.restart(state) and state.profile == same and state.profile.money == saved, "reiniciar repõe o dinheiro")
check(not Shop.owns(state.profile, "meteor") and not state.valid, "reiniciar desfaz compras e tira do ranking")
for _ = 1, 3 do
	Run.finish(state, 100)
	Run.advance(state)
end
check(state.done and Run.total(state) == 400 and not Run.advance(state), "quatro fases fecham a run")

-- Marizetes e a renda por cidade
local Currency = require("../src/shared/Currency")
check(Currency.format(950) == "950" and Currency.format(12400) == "12\u{2009}400" and Currency.format(1234567) == "1\u{2009}234\u{2009}567", "Marizetes agrupa de três em três")
check(Currency.label(720) == "720 Marizetes", "o rótulo leva o nome")
check(Shop.earn("vila", 100) == 200 and Shop.earn("moderna", 100) == 400 and Shop.earn("desconhecida", 100) == 100, "a renda cresce com a cidade")
check(Shop.finishBonus("vila", 3) == 1000 and Shop.finishBonus("moderna", 1) == 1200, "o bônus de fim segue a cidade")
for index = 2, #Run.Phases do
	check(Shop.multiplier(Run.Phases[index]) > Shop.multiplier(Run.Phases[index - 1]), `{Run.Phases[index]} paga mais que {Run.Phases[index - 1]}`)
end
-- o primeiro upgrade (90) sai com menos de 10% da vila destruída (1271 de resistência no total)
check(Shop.earn("vila", math.ceil(1271 * 0.05)) >= Shop.UpgradeCost[1], "o primeiro upgrade cai nos primeiros golpes da vila")
-- run completa a 80% e 3 estrelas, com a resistência medida em tests/income.luau
local measured = { vila = 1271, porto = 4505, reino = 5086, moderna = 5632 }
local total = 0
for _, id in Run.Phases do
	total += Shop.earn(id, math.floor(measured[id] * 0.8)) + Shop.finishBonus(id, 3)
end
local catalog = 15700 + 52644 + 9450
check(total / catalog >= 0.55 and total / catalog <= 0.75 and total < catalog, `a run rende {total} Marizetes, {math.floor(total / catalog * 100)}% do catálogo`)

if failures > 0 then
	error(`{failures} falha(s)`)
end
-- skins e conjuntos
local Skins = require("../src/shared/Skins")
local seen, free = {}, 0
for _, skin in Skins.List do
	assert(not seen[skin.id], "skin repetida: " .. skin.id)
	seen[skin.id] = true
	free += if skin.free then 1 else 0
	for _, key in { "robe", "trim", "legs", "boots", "grip", "shaft", "glow", "spark", "marker" } do
		assert(#(skin :: any)[key] == 3, `{skin.id} sem a cor {key}`)
	end
end
assert(#Skins.List == 8 and free == 2, "oito skins, duas grátis")
assert(Skins.get("apagada").id == Skins.Default, "id desconhecido volta ao padrão")

-- loja: só aparência, comprar e ganhar
local Store = require("../src/shared/Store")
local mine = {}
assert(Store.owns(mine, "skin", "aprendiz") and Store.owns(mine, "set", "campo") and Store.owns(mine, "trail", "nenhum"), "grátis de todos")
assert(not Store.owns(mine, "skin", "druida") and not Store.owns(mine, "trail", "apoiador"), "pago começa fechado")
assert(Store.buy(mine, "skin", "druida"), "compra libera")
assert(Store.owns(mine, "skin", "druida") and not Store.owns(mine, "set", "druida"), "skin não traz as armas")
assert(not Store.buy(mine, "skin", "druida"), "não compra duas vezes")
assert(not Store.buy(mine, "trail", "veterano") and not Store.buy(mine, "win", "podio"), "prêmio não se compra")
assert(not Store.buy(mine, "trail", "apoiador"), "rastro do apoiador não é vendido sozinho")
assert(Store.buy(mine, "supporter", "apoiador") and Store.owns(mine, "trail", "apoiador"), "apoiador traz o rastro")
assert(not Store.owns(mine, "skin", "nada") and not Store.buy(mine, "xx", "yy"), "desconhecido recusado")
assert(Store.encode(Store.decode(Store.encode(mine))) == Store.encode(mine), "a posse volta igual")
for _, item in Store.Items do
	assert((item.price > 0) == (item.kind == "pass"), "só o que é vendido tem preço: " .. item.id)
end

-- tela pequena: nada se sobrepõe no celular deitado
local Layout = require("../src/shared/Layout")
for _, screen in { { 667, 375 }, { 800, 360 }, { 844, 390 }, { 932, 430 }, { 1024, 768 } } do
	local scale = Layout.scale(screen[1], screen[2], true)
	local width, height = screen[1] / scale, screen[2] / scale
	local right = width / 2 + 3 * Layout.slot(true) -- borda do sexto slot
	-- botão de pulo do Roblox em tela pequena: 70 px, a 95 da direita
	assert(right <= width - 95 / scale, `slot encosta no pulo em {screen[1]}x{screen[2]}`)
	assert(width / 2 - 3 * Layout.slot(true) >= 0, "slots cabem na largura")
	assert(height >= 500, `painéis cabem na altura em {screen[1]}x{screen[2]}`)
	assert(308 <= height - 90 / scale, "coluna da direita acima do pulo")
end
assert(Layout.scale(1920, 1080, false) == 1, "no computador nada muda")

print("tudo certo")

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

local Run = require("../src/shared/Run")
local state = Run.new(Shop.newProfile())
check(Run.city(state) == "vila" and #Run.Phases == 4, "a run começa na vila e tem quatro fases")
state.profile.money = 2000
Shop.buyWeapon(state.profile, "bolt")
Shop.buyUpgrade(state.profile, "bolt", "Damage")
check(not Run.advance(state), "não avança sem concluir a fase")
check(Run.finish(state, 100) and Shop.level(state.profile, "bolt", "Damage") == 1, "concluir zera os upgrades")
check(Shop.owns(state.profile, "bolt") and not Run.finish(state, 1), "a arma fica e a fase só conta uma vez")
Shop.buyUpgrade(state.profile, "bolt", "Radius")
check(Run.advance(state) and Run.city(state) == "porto", "a próxima fase é o porto")
check(Shop.level(state.profile, "bolt", "Radius") == 2, "o comprado na parada vale na fase seguinte")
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

if failures > 0 then
	error(`{failures} falha(s)`)
end
print("tudo certo")

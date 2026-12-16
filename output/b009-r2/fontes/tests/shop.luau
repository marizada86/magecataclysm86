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
check(not Shop.buyWeapon(profile, "bolt", false), "sem dinheiro não compra")
profile.money = 100000
check(Shop.buyWeapon(profile, "hurricane", false) and profile.weapons[2] == "hurricane", "compra entra no slot 2")
check(Shop.buyWeapon(profile, "bolt", false) and profile.weapons[3] == "bolt", "a próxima entra no slot 3")
check(profile.money == 100000 - 3800, "preço descontado")
check(not Shop.buyWeapon(profile, "bolt", false), "não compra duas vezes")
check(not Shop.buyWeapon(profile, "lance", false) and Shop.buyWeapon(profile, "lance", true), "game pass libera a compra")
check(not Shop.buyWeapon(profile, 7, true), "pedido inválido é recusado")

local before = profile.money
for _ = 1, 4 do
	Shop.buyUpgrade(profile, "fire", "Damage")
end
check(Shop.level(profile, "fire", "Damage") == 5 and before - profile.money == 2250, "quatro upgrades até o nível 5")
check(not Shop.buyUpgrade(profile, "fire", "Damage"), "não passa do nível máximo")
check(not Shop.buyUpgrade(profile, "fire", "Money"), "atributo desconhecido é recusado")
local money = profile.money
check(Shop.buyUpgrade(profile, "bolt", "Radius") and money - profile.money == 300, "upgrade do raio custa o dobro")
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

local Cities = require("../src/shared/Cities")
check(Cities.allowed("vila", false) and Cities.allowed("reino", false), "vila e reino são grátis")
check(not Cities.allowed("moderna", false) and Cities.allowed("porto", true), "cidades do passe")
check(not Cities.allowed("outra", true), "cidade desconhecida é recusada")
local holder = Shop.newProfile()
check(Shop.grantPass(holder) and holder.weapons[2] == "meteor" and not Shop.grantPass(holder), "o passe entrega o meteoro uma vez")

if failures > 0 then
	error(`{failures} falha(s)`)
end
print("tudo certo")

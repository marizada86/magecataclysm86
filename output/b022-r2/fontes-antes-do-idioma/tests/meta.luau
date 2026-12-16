--!strict
-- lune run tests/meta : idioma, desafio do dia, conquistas, loja escondida e run de uma cidade.
local process = require("@lune/process")
local Lang = require("../src/shared/Lang")
local Daily = require("../src/shared/Daily")
local Achievements = require("../src/shared/Achievements")
local Store = require("../src/shared/Store")
local Run = require("../src/shared/Run")
local Shop = require("../src/shared/Shop")
local Cities = require("../src/shared/Cities")
local Skins = require("../src/shared/Skins")

local failures = 0
local function check(ok: boolean, message: string)
	print((if ok then "ok   " else "FALHA") .. " " .. message)
	if not ok then
		failures += 1
	end
end
local function english(text: string, expected: string)
	local got = Lang.translate(text, "en")
	check(got == expected, `"{text}" → "{got}"`)
end

check(Lang.pick("pt-br") == "pt" and Lang.pick("en-us") == "en", "idioma pelo locale")
check(Lang.translate("Jogar", "pt") == "Jogar", "em português nada muda")
english("Fase 2/4 · Porto na Neve: 40% / 80%", "Phase 2/4 · Snow Harbor: 40% / 80%")
english("Desafio do dia · Raio · Reino do Vale", "Daily challenge · Bolt · Valley Kingdom")
english("3 · Espada", "3 · Sword")
english("DESAFIO DO DIA · Cajado do Raio", "DAILY CHALLENGE · Lightning Staff")
english("Desafio: só o Cajado do Fogo", "Challenge: Fire Staff only")
english("Dano · nível 2/5", "Damage · level 2/5")
english("Botas de Hermes: Pulo · nível 1/5", "Hermes Boots: Jump · level 1/5")
english("Arquimago  ✓", "Archmage  ✓")
english("Comprar Druida · 100 R$ (simulado)", "Buy Druid · 100 R$ (simulated)")
english("Rastro de Faíscas  ·  feche uma fase", "Spark Trail  ·  clear a phase")
english("Conquista: Vitória: Confete", "Unlocked: Victory: Confetti")
english("★★☆\nFase 0:45.0 · recorde 0:40.0 · bônus $200\nclique para jogar de novo", "★★☆\nTime 0:45.0 · best 0:40.0 · bonus $200\nclick to play again")
english("12º", "#12")
english("92 dano", "92 damage")
english("$ 500", "$ 500")

local names = {}
for _, item in Shop.Weapons do
	table.insert(names, item.name)
	table.insert(names, item.short)
end
for _, city in Cities.List do
	table.insert(names, city.name)
end
for _, item in Store.Items do
	table.insert(names, item.name)
	if item.how then
		table.insert(names, item.how)
	end
end
for _, skin in Skins.List do
	table.insert(names, skin.set)
end
local missing = {}
for _, name in names do
	if not Lang.EN[name] then
		table.insert(missing, name)
	end
end
check(#missing == 0, `todo nome de conteúdo tem inglês {table.concat(missing, ", ")}`)

check(Daily.day(0) == 0 and Daily.day(86399) == 0 and Daily.day(86400) == 1, "o dia vira à meia-noite UTC")
local pairs_, weapons = {}, true
for day = 100, 123 do
	local weapon, city = Daily.pick(day)
	pairs_[`{weapon} {city}`] = true
	weapons = weapons and Shop.challengeProfile(weapon) ~= nil and Cities.find(city) ~= nil
end
local count = 0
for _ in pairs_ do
	count += 1
end
check(weapons, "todo desafio do dia usa arma e cidade que existem")
check(count == 24, `24 dias dão 24 duplas: {count}`)
check(#Daily.Weapons == #Shop.Weapons, "todas as armas entram no rodízio")

local run = Run.new(Shop.newProfile(), { "porto" })
check(Run.city(run) == "porto" and Run.finish(run, 30) and run.done, "desafio do dia termina numa cidade só")
check(#Run.new(Shop.newProfile()).phases == 4, "a run normal continua com quatro")

local function ids(event: string, info: any): string
	local result = {}
	for _, prize in Achievements.unlocks(event, info) do
		table.insert(result, prize.id)
		local item = Store.find(prize.slot, prize.id)
		check(item ~= nil and item.kind == "earned", `prêmio {prize.id} existe e não é vendido`)
	end
	return table.concat(result, ",")
end
check(ids("phase", { stars = 2 }) == "faiscas", "fechar fase dá faíscas")
check(ids("phase", { stars = 3 }) == "faiscas,confete", "três estrelas dão confete")
check(ids("finish", { mode = "run" }) == "veterano", "run completa dá veterano")
check(ids("finish", { mode = "desafio" }) == "desafiante", "desafio dá desafiante")
check(ids("finish", { mode = "diario" }) == "", "desafio do dia não conta como desafio longo")
check(ids("daily", { days = 2 }) == "" and ids("daily", { days = 3 }) == "aurora", "três dias dão aurora")

local hidden = 0
for _, item in Store.Items do
	if not Store.visible(item, false) then
		hidden += 1
		check(item.kind == "pass" or item.kind == "supporter", `só o que é vendido se esconde: {item.id}`)
	end
	assert(Store.visible(item, true))
end
check(not Store.Selling and hidden > 0, `publicado sem passes, {hidden} itens pagos não aparecem`)

if failures > 0 then
	process.exit(1)
end
print("tudo certo")

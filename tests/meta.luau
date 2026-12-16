--!strict
-- lune run tests/meta (nesta pasta): idioma, desafio do dia, conquistas, loja escondida e run de uma cidade.
local fs = require("@lune/fs")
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
local function reads(text: string, en: string, pt: string)
	local got, other = Lang.translate(text, "en"), Lang.translate(text, "pt")
	check(got == en and other == pt, `{text} → "{got}" · "{other}"`)
end

check(Lang.pick("pt-br") == "pt" and Lang.pick("en-us") == "en" and Lang.pick("es-es") == "en", "idioma pelo locale")
reads("{menu.play}", "Play", "Jogar")
reads(
	Lang.key("hud.ruinPhase", "2/4", "{city.porto}", 40, 80),
	"Phase 2/4 · Snow Harbor: 40% / 80%",
	"Fase 2/4 · Porto na Neve: 40% / 80%"
)
reads(
	Lang.key("menu.dailyToday", "{weapon.bolt.short}", "{city.reino}"),
	"Daily challenge · Bolt · Valley Kingdom",
	"Desafio do dia · Raio · Reino do Vale"
)
reads(
	Lang.key("shop.levelOf", "{move.boots}", "{attr.Jump}", 1, 5),
	"Hermes Boots: Jump · level 1/5",
	"Botas de Hermes: Pulo · nível 1/5"
)
reads(Lang.key("msg.achievement", "{win.confete}"), "Unlocked: Victory: Confetti", "Conquista: Vitória: Confete")
reads(Lang.key("wall.place", 12), "#12", "12º")
reads(Lang.key("result.times", "0:45.0", "0:40.0", 200), "Time 0:45.0 · best 0:40.0 · bonus 200 Marizetes", "Fase 0:45.0 · recorde 0:40.0 · bônus 200 Marizetes")
reads("{num.damage:92}", "92 damage", "92 dano")
reads("$ 500", "$ 500", "$ 500")

-- as duas línguas têm o mesmo conjunto de pedaços
local uneven = {}
for key, entry in Lang.Text do
	local function marks(text: string): string
		local found = {}
		for mark in string.gmatch(text, "%%%d") do
			table.insert(found, mark)
		end
		table.sort(found)
		return table.concat(found)
	end
	if #entry ~= 2 or entry[1] == "" or entry[2] == "" or marks(entry[1]) ~= marks(entry[2]) then
		table.insert(uneven, key)
	end
end
check(#uneven == 0, `toda chave tem inglês e português {table.concat(uneven, ", ")}`)

-- todo nome de conteúdo é uma chave que existe
local names = {}
for _, item in Shop.Weapons do
	table.insert(names, item.name)
	table.insert(names, item.short)
end
for _, item in Shop.Movement do
	table.insert(names, item.name)
end
for _, name in Shop.AttributeNames do
	table.insert(names, name)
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
	local key = string.match(name, "^{([%w%.]+)}$")
	if not key or not Lang.Text[key] then
		table.insert(missing, name)
	end
end
check(#missing == 0, `todo nome de conteúdo tem tradução {table.concat(missing, ", ")}`)

-- nenhum texto de tela escrito direto no código, e nenhuma chave inexistente
local unknown, loose = {}, {}
local function scan(folder: string)
	for _, name in fs.readDir(folder) do
		local path = `{folder}/{name}`
		if fs.isDir(path) then
			scan(path)
		elseif name ~= "Lang.luau" then
			for index, line in string.split(fs.readFile(path), "\n") do
				if string.match(line, "^%s*%-%-") or string.find(line, "print(", 1, true) or string.find(line, "warn(", 1, true) then
					continue
				end
				for key in string.gmatch(line, "[\"\\]{(%a+%.[%w%.]+)[}:]") do
					if not Lang.Text[key] then
						table.insert(unknown, `{name}:{index} {key}`)
					end
				end
				for key in string.gmatch(line, 'Lang%.key%("([%w%.]+)"') do
					if not Lang.Text[key] then
						table.insert(unknown, `{name}:{index} {key}`)
					end
				end
				for literal in string.gmatch(line, '"([^"]*)"') do
					-- o botão de idioma mostra o nome do outro, escrito nele mesmo
					if literal ~= "Português" and string.find(literal, "[\128-\255]") and string.find(literal, "%a%a%a") then
						table.insert(loose, `{name}:{index} {literal}`)
					end
				end
				for literal in string.gmatch(line, "%.Text = \"([^\"]*)\"") do
					if string.find(literal, "%a%a") and not string.find(literal, "{", 1, true) then
						table.insert(loose, `{name}:{index} {literal}`)
					end
				end
			end
		end
	end
end
scan("src")
check(#unknown == 0, `toda chave usada existe {table.concat(unknown, ", ")}`)
check(#loose == 0, `nenhum texto solto no código {table.concat(loose, ", ")}`)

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

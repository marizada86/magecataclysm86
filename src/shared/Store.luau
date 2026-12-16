--!strict
-- O que existe na tela Skins e quem pode usar. Tudo é aparência: nada muda o tempo.
local Skins = require("./Skins")
local Lang = require("./Lang")

local Store = {}

-- free: de todos · pass: comprado · earned: ganho jogando · supporter: vem com o Apoiador
export type Kind = "free" | "pass" | "earned" | "supporter"
export type Item = { slot: string, id: string, name: string, kind: Kind, price: number, how: string? }

-- preços a testar, em Robux; só valem depois de criar os passes
Store.Price = { skin = 100, set = 200, trail = 75, win = 75, supporter = 100 }
Store.Attribute = { skin = "Skin", set = "Conjunto", trail = "Rastro", win = "Vitoria" }
Store.Default = { skin = "aprendiz", set = "aprendiz", trail = "nenhum", win = "nenhum" }

local function item(slot: string, id: string, name: string, kind: Kind, how: string?): Item
	local price = if kind == "pass" then (Store.Price :: any)[slot] else 0
	return { slot = slot, id = id, name = name, kind = kind, price = price, how = how }
end

Store.Items = {} :: { Item }
for _, skin in Skins.List do
	table.insert(Store.Items, item("skin", skin.id, skin.name, if skin.free then "free" else "pass"))
end
for _, skin in Skins.List do
	table.insert(Store.Items, item("set", skin.id, skin.set, if skin.free then "free" else "pass"))
end
for _, extra in {
	item("trail", "nenhum", "{trail.nenhum}", "free"),
	item("trail", "brasas", "{trail.brasas}", "pass"),
	item("trail", "neve", "{trail.neve}", "pass"),
	item("trail", "folhas", "{trail.folhas}", "pass"),
	item("trail", "veterano", "{trail.veterano}", "earned", "{how.run}"),
	item("trail", "faiscas", "{trail.faiscas}", "earned", "{how.phase}"),
	item("trail", "desafiante", "{trail.desafiante}", "earned", "{how.challenge}"),
	item("trail", "aurora", "{trail.aurora}", "earned", "{how.daily}"),
	item("trail", "apoiador", "{trail.apoiador}", "supporter", "{how.supporter}"),
	item("win", "nenhum", "{win.nenhum}", "free"),
	item("win", "fogos", "{win.fogos}", "pass"),
	item("win", "moedas", "{win.moedas}", "pass"),
	item("win", "podio", "{win.podio}", "earned", "{how.top}"),
	item("win", "confete", "{win.confete}", "earned", "{how.stars}"),
	item("supporter", "apoiador", "{supporter.apoiador}", "pass"),
} do
	table.insert(Store.Items, extra)
end

-- publicado, o que é vendido fica escondido até os passes existirem (B-017)
Store.Selling = false

function Store.visible(item: Item, studio: boolean): boolean
	return Store.Selling or studio or (item.kind ~= "pass" and item.kind ~= "supporter")
end

function Store.key(slot: string, id: string): string
	return `{slot}:{id}`
end

function Store.find(slot: unknown, id: unknown): Item?
	for _, found in Store.Items do
		if found.slot == slot and found.id == id then
			return found
		end
	end
	return nil
end

function Store.list(slot: string): { Item }
	local result = {}
	for _, found in Store.Items do
		if found.slot == slot then
			table.insert(result, found)
		end
	end
	return result
end

function Store.owns(owned: { [string]: boolean }, slot: unknown, id: unknown): boolean
	local found = Store.find(slot, id)
	if not found then
		return false
	end
	if found.kind == "free" then
		return true
	elseif found.kind == "supporter" then
		return owned["supporter:apoiador"] == true
	end
	return owned[Store.key(found.slot, found.id)] == true
end

-- só o que é vendido; o que se ganha jogando não tem preço
function Store.buy(owned: { [string]: boolean }, slot: unknown, id: unknown): (boolean, string)
	local found = Store.find(slot, id)
	if not found then
		return false, "{error.unknownItem}"
	elseif found.kind ~= "pass" then
		return false, "{error.notSold}"
	elseif Store.owns(owned, slot, id) then
		return false, "{error.have}"
	end
	owned[Store.key(found.slot, found.id)] = true
	return true, Lang.key("store.unlocked", found.name)
end

-- a lista viaja e é salva como um texto só
function Store.encode(owned: { [string]: boolean }): string
	local keys = {}
	for key in owned do
		table.insert(keys, key)
	end
	table.sort(keys)
	return table.concat(keys, ",")
end

function Store.decode(text: unknown): { [string]: boolean }
	local owned = {}
	if type(text) == "string" then
		for key in string.gmatch(text, "[^,]+") do
			owned[key] = true
		end
	end
	return owned
end

return Store

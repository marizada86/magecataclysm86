--!strict
-- Regras da loja, sem serviços do Roblox para poderem ser testadas fora do Studio.
local Shop = {}

export type Weapon = {
	id: string, -- também é o nome da magia
	name: string,
	short: string, -- texto do slot
	price: number,
	tier: number, -- multiplica o preço dos upgrades
}
export type Profile = {
	money: number,
	weapons: { string }, -- na ordem de compra: é a ordem dos slots 1, 2, 3...
	items: { string }, -- itens de movimento comprados
	locked: boolean?, -- desafio: não se compra outra arma
	levels: { [string]: { [string]: number } },
}

local function weapon(id: string, name: string, short: string, price: number, tier: number): Weapon
	return { id = id, name = name, short = short, price = price, tier = tier }
end

Shop.Weapons = {
	weapon("fire", "Cajado do Fogo", "Fogo", 0, 1),
	weapon("bolt", "Cajado do Raio", "Raio", 700, 1.25),
	weapon("hurricane", "Cajado do Vento", "Furacão", 1800, 1.5),
	weapon("slash", "Espada Mágica", "Espada", 3000, 1.75),
	weapon("meteor", "Cajado do Meteoro", "Meteoro", 4200, 2),
	weapon("lance", "Lança do Fim", "Lança", 6000, 2.25),
}
Shop.Attributes = { "Damage", "Radius", "Range", "Cooldown" }
Shop.AttributeNames = {
	Damage = "Dano",
	Radius = "Tamanho",
	Range = "Alcance",
	Cooldown = "Recarga",
	Speed = "Velocidade",
	Jump = "Pulo",
	Glide = "Planar (queda)",
}

export type Item = { id: string, name: string, price: number, attributes: { string } }

local function movement(id: string, name: string, price: number, attributes: { string }): Item
	return { id = id, name = name, price = price, attributes = attributes }
end

-- preço zero: o personagem já nasce com ele
Shop.Movement = {
	movement("speed", "Corrida", 0, { "Speed" }),
	movement("boots", "Botas de Hermes", 900, { "Jump", "Glide" }),
	movement("teleport", "Teleporte", 1800, { "Range", "Cooldown" }),
}
Shop.MaxLevel = 5
Shop.UpgradeCost = { 90, 180, 360, 720 } -- para sair do nível 1, 2, 3 e 4
Shop.FinishBonus = 200
Shop.StarBonus = 100

function Shop.find(id: unknown): Weapon?
	for _, item in Shop.Weapons do
		if item.id == id then
			return item
		end
	end
	return nil
end

function Shop.findItem(id: unknown): Item?
	for _, item in Shop.Movement do
		if item.id == id then
			return item
		end
	end
	return nil
end

function Shop.hasItem(profile: Profile, id: string): boolean
	local item = Shop.findItem(id)
	return item ~= nil and (item.price == 0 or table.find(profile.items, id) ~= nil)
end

function Shop.owns(profile: Profile, id: string): boolean
	return table.find(profile.weapons, id) ~= nil
end

function Shop.level(profile: Profile, id: string, attribute: string): number
	local levels = profile.levels[id]
	return levels and levels[attribute] or 1
end

function Shop.upgradeCost(id: string, level: number): number
	local item = Shop.find(id)
	return math.floor(Shop.UpgradeCost[level] * (if item then item.tier else 1))
end

-- o desafio começa e termina com a mesma arma
function Shop.challengeProfile(id: unknown): Profile?
	local item = Shop.find(id)
	if not item then
		return nil
	end
	local profile = Shop.newProfile()
	profile.weapons = { item.id }
	profile.locked = true
	return profile
end

function Shop.newProfile(): Profile
	return { money = 0, weapons = { "fire" }, items = {}, levels = {} }
end

-- dados salvos podem estar velhos ou incompletos
function Shop.sanitize(data: any): Profile
	local profile = Shop.newProfile()
	if type(data) ~= "table" then
		return profile
	end
	local money = data.money
	if type(money) == "number" and money >= 0 and money < 1e12 then
		profile.money = math.floor(money)
	end
	if type(data.weapons) == "table" then
		for _, id in data.weapons do
			if Shop.find(id) and not Shop.owns(profile, id) then
				table.insert(profile.weapons, id)
			end
		end
	end
	if type(data.items) == "table" then
		for _, id in data.items do
			if Shop.findItem(id) and not Shop.hasItem(profile, id) then
				table.insert(profile.items, id)
			end
		end
	end
	if type(data.levels) == "table" then
		for id, levels in data.levels do
			local item = Shop.findItem(id)
			if (Shop.find(id) or item) and type(levels) == "table" then
				local clean = {}
				for _, attribute in if item then item.attributes else Shop.Attributes do
					local level = levels[attribute]
					if type(level) == "number" then
						clean[attribute] = math.clamp(math.floor(level), 1, Shop.MaxLevel)
					end
				end
				profile.levels[id :: string] = clean
			end
		end
	end
	return profile
end

-- as compras devolvem a mensagem que o jogador lê
function Shop.buyWeapon(profile: Profile, id: unknown): (boolean, string)
	local item = Shop.find(id)
	if not item then
		return false, "Arma desconhecida"
	end
	if profile.locked then
		return false, "No desafio a arma é travada"
	end
	if Shop.owns(profile, item.id) then
		return false, "Você já tem essa arma"
	end
	if profile.money < item.price then
		return false, "Dinheiro insuficiente"
	end
	profile.money -= item.price
	table.insert(profile.weapons, item.id)
	return true, `{item.name} no slot {#profile.weapons}`
end

function Shop.buyItem(profile: Profile, id: unknown): (boolean, string)
	local item = Shop.findItem(id)
	if not item then
		return false, "Item desconhecido"
	end
	if Shop.hasItem(profile, item.id) then
		return false, "Você já tem esse item"
	end
	if profile.money < item.price then
		return false, "Dinheiro insuficiente"
	end
	profile.money -= item.price
	table.insert(profile.items, item.id)
	return true, item.name
end

-- serve para armas e para itens de movimento
function Shop.buyUpgrade(profile: Profile, id: unknown, attribute: unknown): (boolean, string)
	local weaponFound, moveFound = Shop.find(id), Shop.findItem(id)
	local item = (weaponFound or moveFound) :: any
	local owned = item ~= nil
		and (if weaponFound then Shop.owns(profile, item.id) else Shop.hasItem(profile, item.id))
	if not owned then
		return false, "Upgrade indisponível"
	end
	local key = attribute :: string
	local allowed = if moveFound then moveFound.attributes else Shop.Attributes
	if type(attribute) ~= "string" or not table.find(allowed, key) then
		return false, "Upgrade desconhecido"
	end
	local level = Shop.level(profile, item.id, key)
	if level >= Shop.MaxLevel then
		return false, "Nível máximo"
	end
	local cost = Shop.upgradeCost(item.id, level)
	if profile.money < cost then
		return false, "Dinheiro insuficiente"
	end
	profile.money -= cost
	local levels = profile.levels[item.id] or {}
	levels[key] = level + 1
	profile.levels[item.id] = levels
	return true, `{(Shop.AttributeNames :: any)[key]} nível {level + 1}`
end

return Shop

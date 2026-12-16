--!strict
-- Regras da loja, sem serviços do Roblox para poderem ser testadas fora do Studio.
local Shop = {}

export type Weapon = {
	id: string, -- também é o nome da magia
	name: string,
	short: string, -- texto do slot
	price: number,
	pass: boolean, -- só pode ser comprada com o game pass
	tier: number, -- multiplica o preço dos upgrades
}
export type Profile = {
	money: number,
	weapons: { string }, -- na ordem de compra: é a ordem dos slots 1, 2, 3...
	levels: { [string]: { [string]: number } },
}

local function weapon(id: string, name: string, short: string, price: number, pass: boolean, tier: number): Weapon
	return { id = id, name = name, short = short, price = price, pass = pass, tier = tier }
end

Shop.Weapons = {
	weapon("fire", "Cajado do Fogo", "Fogo", 0, false, 1),
	weapon("bolt", "Cajado do Raio", "Raio", 800, false, 2),
	weapon("hurricane", "Cajado do Vento", "Furacão", 3000, false, 3),
	weapon("slash", "Espada Mágica", "Espada", 6000, true, 4),
	weapon("meteor", "Cajado do Meteoro", "Meteoro", 12000, true, 5),
	weapon("lance", "Lança do Fim", "Lança", 30000, true, 6),
}
Shop.Attributes = { "Damage", "Radius", "Range", "Cooldown" }
Shop.AttributeNames = { Damage = "Dano", Radius = "Tamanho", Range = "Alcance", Cooldown = "Recarga" }
Shop.MaxLevel = 5
Shop.UpgradeCost = { 150, 300, 600, 1200 } -- para sair do nível 1, 2, 3 e 4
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

function Shop.owns(profile: Profile, id: string): boolean
	return table.find(profile.weapons, id) ~= nil
end

function Shop.level(profile: Profile, id: string, attribute: string): number
	local levels = profile.levels[id]
	return levels and levels[attribute] or 1
end

function Shop.upgradeCost(id: string, level: number): number
	local item = Shop.find(id)
	return Shop.UpgradeCost[level] * (if item then item.tier else 1)
end

function Shop.newProfile(): Profile
	return { money = 0, weapons = { "fire" }, levels = {} }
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
	if type(data.levels) == "table" then
		for id, levels in data.levels do
			if Shop.find(id) and type(levels) == "table" then
				local clean = {}
				for _, attribute in Shop.Attributes do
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

-- o passe libera as compras marcadas e entrega o Cajado do Meteoro na hora
function Shop.grantPass(profile: Profile): boolean
	if Shop.owns(profile, "meteor") then
		return false
	end
	table.insert(profile.weapons, "meteor")
	return true
end

-- as compras devolvem a mensagem que o jogador lê
function Shop.buyWeapon(profile: Profile, id: unknown, hasPass: boolean): (boolean, string)
	local item = Shop.find(id)
	if not item then
		return false, "Arma desconhecida"
	end
	if Shop.owns(profile, item.id) then
		return false, "Você já tem essa arma"
	end
	if item.pass and not hasPass then
		return false, "Exige o game pass Acesso Total"
	end
	if profile.money < item.price then
		return false, "Dinheiro insuficiente"
	end
	profile.money -= item.price
	table.insert(profile.weapons, item.id)
	return true, `{item.name} no slot {#profile.weapons}`
end

function Shop.buyUpgrade(profile: Profile, id: unknown, attribute: unknown): (boolean, string)
	local item = Shop.find(id)
	if not item or not Shop.owns(profile, item.id) then
		return false, "Upgrade indisponível"
	end
	local key = attribute :: string
	if type(attribute) ~= "string" or not table.find(Shop.Attributes, key) then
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

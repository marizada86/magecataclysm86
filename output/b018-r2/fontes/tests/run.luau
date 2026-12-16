--!strict
-- Uso, nesta pasta: lune run tests/run
-- Joga a run inteira com um comprador simples, para calibrar preços (serviços simulados).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local Rules = require("../src/shared/Rules")
local Config = require("../src/shared/Config")
local Stats = require("../src/shared/WeaponStats")
local Shop = require("../src/shared/Shop")
local Cities = require("../src/shared/Cities")
local Run = require("../src/shared/Run")

local V3 = roblox.Vector3.new
local FILES: { [string]: string } = { vila = "vila", reino = "map", moderna = "moderna", porto = "porto" }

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

local function load(id: string)
	local Structures = luau.load(fs.readFile("src/server/Structures.luau"), {
		debugName = "Structures",
		environment = {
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
		},
	})()
	local map = roblox.deserializeModel(fs.readFile(`assets/{FILES[id]}.rbxmx`))[1]
	local folder = map:FindFirstChild("Estruturas") :: any
	local buildings = {}
	for _, item in folder:GetDescendants() do
		if item:IsA("BasePart") then
			item.Position = item.CFrame.Position
			if item.Parent.Name ~= "Arvore" then
				table.insert(buildings, item)
			end
		end
	end
	Structures.load(folder)
	return Structures, buildings
end

local function stat(profile: any, id: string, attribute: string): number
	return (Stats :: any)[id][attribute][Shop.level(profile, id, attribute)]
end

local function strike(S: any, profile: any, id: string, target: any)
	local damage, radius, range = stat(profile, id, "Damage"), stat(profile, id, "Radius"), stat(profile, id, "Range")
	local angle = math.random() * math.pi * 2
	local way = V3(math.cos(angle), 0, math.sin(angle))
	local ground = V3(target.X, 0, target.Z)
	if id == "fire" then
		S.burst(target, radius, damage, 50)
	elseif id == "bolt" then
		local chain = S.highest(target, Config.Bolt.ChainRadius, Config.Bolt.ChainCount, 14)
		S.blast(target, radius, 4, radius * 0.55, radius, 60, damage)
		for _, position in chain do
			S.blast(position, radius * 0.5, 2, 0, radius * 0.5, 60, damage)
		end
	elseif id == "meteor" then
		S.blast(ground, radius, radius * 0.28, radius * 0.55, radius * 0.75, 95, damage)
	elseif id == "slash" then
		local a = ground - way * range / 2
		S.slash(a, a + way * range, radius, Config.Slash.Height, 70, damage)
	elseif id == "hurricane" then
		local travelled = 0
		while travelled < range do
			travelled += Config.Hurricane.Speed * Config.Hurricane.Step
			S.vortex(ground + way * (travelled - range / 2), radius, Config.Hurricane.Lift, damage)
		end
	elseif id == "lance" then
		local from = V3(target.X, 4, target.Z) - way * math.min(60, range * 0.5)
		local hurt = {}
		for step = -3, 3 do
			local turned = angle + math.rad(step * 15)
			S.beam(from, from + V3(math.cos(turned), 0, math.sin(turned)) * range, radius, Config.Lance.Impulse, damage, hurt)
		end
	end
end

local EXTRA: { [string]: number } = { meteor = 0.5, lance = 3.5 }

-- compra a próxima arma quando dá; senão melhora a mais nova, um atributo de cada vez
local function shopping(profile: any)
	while true do
		local bought = false
		local nextWeapon = if profile.locked then nil else Shop.Weapons[#profile.weapons + 1]
		if nextWeapon and profile.money >= nextWeapon.price then
			bought = Shop.buyWeapon(profile, nextWeapon.id)
		else
			local id = profile.weapons[#profile.weapons]
			local lowest, level = nil, Shop.MaxLevel
			for _, attribute in Shop.Attributes do
				if Shop.level(profile, id, attribute) < level then
					lowest, level = attribute, Shop.level(profile, id, attribute)
				end
			end
			-- guarda dinheiro quando a próxima arma está perto
			local saving = nextWeapon and profile.money > nextWeapon.price * 0.6
			if lowest and not saving and profile.money >= Shop.upgradeCost(id, level) then
				bought = Shop.buyUpgrade(profile, id, lowest)
			end
		end
		if not bought then
			return
		end
	end
end

local function playRun(seed: number, buys: boolean, challenge: string?)
	math.randomseed(seed)
	local state = Run.new(if challenge then Shop.challengeProfile(challenge) :: Shop.Profile else Shop.newProfile())
	local profile = state.profile
	while true do
		local city = Cities.find(Run.city(state)) :: Cities.City
		local S, buildings = load(city.id)
		local seconds, shots = 0, 0
		while S.percent() < Config.Round.Goal and shots < 3000 do
			if buys then
				shopping(profile)
			end
			local standing = {}
			for _, part in buildings do
				if part.CanCollide ~= false then
					table.insert(standing, part)
				end
			end
			local id = profile.weapons[#profile.weapons]
			strike(S, profile, id, standing[math.random(1, #standing)].Position)
			profile.money += S.take()
			seconds += stat(profile, id, "Cooldown") + 0.5 + (EXTRA[id] or 0)
			shots += 1
		end
		local stars = Rules.stars(seconds, city.three, city.two)
		profile.money += Shop.FinishBonus + Shop.StarBonus * stars
		local weapons = #profile.weapons
		Run.finish(state, seconds)
		if S.percent() < Config.Round.Goal then
			error(`{city.name} não fecha com {profile.weapons[#profile.weapons]}`)
		end
		if seed == 1 and not challenge then
			print(
				`     {city.name}: {math.round(seconds)} s · {stars} estrela(s) · {weapons} arma(s) · sobra $ {profile.money}`
			)
		end
		if not Run.advance(state) then
			break
		end
	end
	return Run.total(state), #profile.weapons
end

local total, weapons = 0, 0
for seed = 1, 3 do
	local seconds, owned = playRun(seed, true)
	total += seconds / 3
	weapons += owned / 3
end
local plain = playRun(1, false)
for _, item in Shop.Weapons do
	local seconds = playRun(1, true, item.id)
	print(`     desafio {item.short}: {math.round(seconds)} s ({string.format("%.1f", seconds / 60)} min)`)
end
print(`     run comprando: {math.round(total)} s ({string.format("%.1f", total / 60)} min), {math.round(weapons)} armas no fim`)
print(`     run sem comprar nada: {math.round(plain)} s`)
-- a simulação não anda nem erra a mira: um jogador leva bem mais que isso
local ok = total >= 4.5 * 60 and total <= 9 * 60 and weapons >= 3 and plain > total * 2
print(if ok then "ok   a run dura o esperado e comprar faz diferença" else "FALHA calibrar a economia da run")
if not ok then
	error("1 falha")
end
print("tudo certo")

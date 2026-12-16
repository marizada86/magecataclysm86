--!strict
-- Uso, nesta pasta: lune run tests/round
-- Joga cada arma sozinha na vila (serviços simulados) para calibrar as rodadas.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local Rules = require("../src/shared/Rules")
local Config = require("../src/shared/Config")
local Stats = require("../src/shared/WeaponStats")

local V3 = roblox.Vector3.new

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

local failures = 0
local function check(ok: boolean, message: string)
	print((if ok then "ok   " else "FALHA") .. " " .. message)
	if not ok then
		failures += 1
	end
end

local function load()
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
	local map = roblox.deserializeModel(fs.readFile("assets/vila.rbxmx"))[1]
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
	assert(#Structures.floating() == 0, "a vila tem peças soltas")
	return Structures, buildings
end

-- um golpe de cada arma, mirando uma peça que ainda está de pé
local function strike(S: any, id: string, level: number, target: any)
	local function stat(attribute: string): number
		return (Stats :: any)[id][attribute][level]
	end
	local damage, radius, range = stat("Damage"), stat("Radius"), stat("Range")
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
		local H = Config.Hurricane
		local travelled = 0
		while travelled < range do
			travelled += H.Speed * H.Step
			S.vortex(ground + way * (travelled - range / 2), radius, H.Lift, damage)
		end
	elseif id == "lance" then
		local from = V3(target.X, 4, target.Z) - way * math.min(60, range * 0.5)
		local hurt = {}
		for step = -3, 3 do
			local turned = angle + math.rad(step * 15)
			local aim = V3(math.cos(turned), 0, math.sin(turned))
			S.beam(from, from + aim * range, radius, Config.Lance.Impulse, damage, hurt)
		end
	end
end

-- tempo que o golpe gasta além da recarga e de mirar
local EXTRA: { [string]: number } = { meteor = 0.5, lance = 3.5, hurricane = 0 }

local function play(id: string, level: number): number
	local total = 0
	for seed = 1, 3 do
		math.randomseed(seed)
		local Structures, buildings = load()
		local shots = 0
		while Structures.percent() < Config.Round.Goal and shots < 600 do
			local standing = {}
			for _, part in buildings do
				if part.CanCollide ~= false then
					table.insert(standing, part)
				end
			end
			strike(Structures, id, level, standing[math.random(1, #standing)].Position)
			shots += 1
		end
		total += shots
	end
	return total / 3
end

local times: { [string]: number } = {}
for _, id in { "fire", "bolt", "hurricane", "slash", "meteor", "lance" } do
	local line = {}
	local first, last = 0, 0
	for _, level in { 1, 5 } do
		local shots = play(id, level)
		local seconds = shots * ((Stats :: any)[id].Cooldown[level] + 0.3 + (EXTRA[id] or 0))
		table.insert(line, `nível {level}: {math.round(shots)} golpes, {math.round(seconds)} s`)
		if level == 1 then
			first, times[id] = seconds, seconds
		else
			last = seconds
		end
	end
	print(`     {id}: {table.concat(line, " · ")}`)
	check(last < first * 0.7, `{id}: os upgrades encurtam a rodada`)
end
for _, id in { "bolt", "hurricane", "slash", "meteor", "lance" } do
	check(times[id] < times.fire, `{id} é mais rápida que o fogo inicial`)
end
-- sem upgrades, as armas do passe não podem resolver a vila sozinhas
for _, id in { "slash", "meteor", "lance" } do
	check(times[id] > times.fire * 0.55, `{id} começa contida`)
end

if failures > 0 then
	error(`{failures} falha(s)`)
end
print("tudo certo")

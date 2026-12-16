--!strict
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Stats = game:GetService("Stats")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Config = require(shared_:WaitForChild("Config"))
local Rules = require(shared_:WaitForChild("Rules"))
local Ground = require(script.Parent:WaitForChild("Ground"))
local Structures = require(script.Parent:WaitForChild("Structures"))
local Spells = require(script.Parent:WaitForChild("Spells"))
local Storms = require(script.Parent:WaitForChild("Storms"))
local Profiles = require(script.Parent:WaitForChild("Profiles"))
local Shop = require(shared_:WaitForChild("Shop"))
local WeaponStats = require(shared_:WaitForChild("WeaponStats"))
local Cities = require(shared_:WaitForChild("Cities"))

local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent
local event = ReplicatedStorage:WaitForChild("CataEvent") :: RemoteEvent

-- destroços não empurram jogadores
PhysicsService:RegisterCollisionGroup("Destrocos")
PhysicsService:RegisterCollisionGroup("Jogadores")
PhysicsService:CollisionGroupSetCollidable("Destrocos", "Jogadores", false)

-- A vila fica em Workspace.Mapa para aparecer no editor; as outras em ServerStorage.Cidades.
-- Cada carregamento usa uma cópia, então os modelos guardados não mudam.
local templates = ServerStorage:WaitForChild("Cidades")
local initial = workspace:WaitForChild("Mapa")
initial.Name = "vila"
initial.Parent = templates

local map: Instance
local city = Cities.find("vila") :: Cities.City

local function loadCity(wanted: Cities.City)
	local previous = workspace:FindFirstChild("Mapa")
	if previous then
		previous:Destroy()
	end
	city = wanted
	map = templates:WaitForChild(city.id):Clone()
	map.Name = "Mapa"
	map.Parent = workspace
	Ground.build(map:WaitForChild("BlocosDeTerreno"), city.half, city.sea)
	Structures.clear()
	Structures.load(map:WaitForChild("Estruturas"))
	workspace:SetAttribute("City", city.id)
end
loadCity(city)

local generation = 0 -- um reset cancela meteoros em voo
local lastCast: { [Player]: { [string]: number } } = {}
local lastReset = 0
local lanceAim: { [Player]: Vector3 } = {}
local casts = 0

local function group(item: Instance)
	if item:IsA("BasePart") then
		item.CollisionGroup = "Jogadores"
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		character.DescendantAdded:Connect(group)
		for _, item in character:GetDescendants() do
			group(item)
		end
	end)
end

Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
	if player.Character then
		for _, item in player.Character:GetDescendants() do
			group(item)
		end
	end
end
-- quem nasceu antes de o chão existir volta para a praça
for _, player in Players:GetPlayers() do
	local spawnLocation = map:FindFirstChild("Spawn") :: BasePart?
	if player.Character and spawnLocation then
		player.Character:PivotTo(spawnLocation.CFrame + Vector3.new(0, 4, 0))
	end
end
Players.PlayerRemoving:Connect(function(player)
	lastCast[player] = nil
	lanceAim[player] = nil
end)

local function ready(player: Player, key: string, cooldown: number): boolean
	local mine = lastCast[player]
	if not mine then
		mine = {}
		lastCast[player] = mine
	end
	local now = os.clock()
	-- pequena folga para a variação de rede
	if now - (mine[key] or 0) < cooldown - 0.05 then
		return false
	end
	mine[key] = now
	return true
end

local function valid(target: Vector3): boolean
	return Rules.validTarget(target.X, target.Y, target.Z, city.half, Config.Map.MinY, Config.Map.MaxY)
end

-- amostra os destroços enviados; as peças já somem por replicação
local function trim(breaks: { any }): { any }
	local limit = Config.Debris.MaxPerEvent
	if #breaks <= limit then
		return breaks
	end
	local result = {}
	local stride = #breaks / limit
	for index = 1, limit do
		result[index] = breaks[math.floor((index - 1) * stride) + 1]
	end
	return result
end

-- Rodada: o relógio começa no primeiro golpe e para ao atingir a meta.
local best: { [string]: number } = {}

local earned: { [Player]: number } = {} -- ganho de cada um nesta rodada

local function pay(player: Player, amount: number)
	local profile = Profiles.get(player)
	if profile and amount > 0 then
		profile.money += amount
		Profiles.changed(player)
	end
end

-- chamar logo depois de um golpe, antes de qualquer espera
local function credit(player: Player)
	local amount = Structures.take()
	if amount > 0 then
		earned[player] = (earned[player] or 0) + amount
		pay(player, amount)
	end
end

Players.PlayerRemoving:Connect(function(player)
	earned[player] = nil
end)

local function newRound()
	table.clear(earned)
	workspace:SetAttribute("RoundStart", nil)
	workspace:SetAttribute("RoundTime", nil)
	workspace:SetAttribute("RoundStars", nil)
	workspace:SetAttribute("CityPercent", 0)
end

local function startRound()
	if workspace:GetAttribute("RoundStart") == nil then
		workspace:SetAttribute("RoundStart", workspace:GetServerTimeNow())
	end
end

local function scoreRound()
	local percent = Structures.percent()
	workspace:SetAttribute("CityPercent", percent)
	local started = workspace:GetAttribute("RoundStart") :: number?
	if not started or workspace:GetAttribute("RoundTime") ~= nil or percent < Config.Round.Goal then
		return
	end
	local seconds = workspace:GetServerTimeNow() - started
	-- recorde separado por cidade, para solo e grupo
	local key = city.id .. (if #Players:GetPlayers() > 1 then " grupo" else " solo")
	best[key] = math.min(best[key] or math.huge, seconds)
	workspace:SetAttribute("RoundBest", best[key])
	local stars = Rules.stars(seconds, city.three, city.two)
	workspace:SetAttribute("RoundStars", stars)
	local bonus = Shop.FinishBonus + Shop.StarBonus * stars
	for player in earned do
		pay(player, bonus)
	end
	workspace:SetAttribute("RoundBonus", bonus)
	workspace:SetAttribute("RoundTime", seconds)
	print(
		`[cataclismo] rodada {key}: {math.round(seconds * 10) / 10} s, `
			.. `{Structures.dealt()} de resistência destruída`
	)
end

local function report(name: string, breaks: { any }, started: number)
	scoreRound()
	print(
		`[cataclismo] {name}: {#breaks} destroços, {Structures.percent()}% destruído, `
			.. `{math.round((os.clock() - started) * 1000)} ms no servidor, {math.round(Stats:GetTotalMemoryUsageMb())} MB`
	)
end

-- atributos da arma nos níveis que o jogador comprou
local function statsFor(player: Player, id: string): Spells.Stats?
	local profile = Profiles.get(player)
	if not profile then
		return nil
	end
	local result = {}
	for _, attribute in Shop.Attributes do
		result[attribute] = (WeaponStats :: any)[id][attribute][Shop.level(profile, id, attribute)]
	end
	return result :: any
end

-- traz o alvo para dentro do alcance, no plano do chão
local function withinRange(from: Vector3, target: Vector3, range: number): Vector3
	local way = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
	if way.Magnitude <= range then
		return target
	end
	local point = from + way.Unit * range
	return Vector3.new(point.X, target.Y, point.Z)
end

local function meteor(player: Player, target: Vector3)
	local stats = statsFor(player, "meteor")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not stats or not root or not valid(target) or not ready(player, "meteor", stats.Cooldown) then
		return
	end
	target = withinRange(root.Position, target, stats.Range)
	startRound()
	target = Ground.surface(target)
	local mine = generation
	event:FireAllClients("warn", target, player, stats.Radius)
	task.delay(Config.Meteor.Warning, function()
		if mine ~= generation then
			return
		end
		local started = os.clock()
		local breaks = Spells.meteor(target, stats)
		credit(player)
		event:FireAllClients("impact", target, trim(breaks), Structures.percent(), stats.Radius)
		report("meteoro", breaks, started)
	end)
end

local function handPosition(player: Player): Vector3?
	local character = player.Character
	if not character then
		return nil
	end
	local hand = (
		character:FindFirstChild("RightHand")
		or character:FindFirstChild("Right Arm")
		or character:FindFirstChild("HumanoidRootPart")
	) :: BasePart?
	return if hand then hand.Position else nil
end

-- O raio para no primeiro obstáculo entre a mão e o alvo.
local function firstHit(origin: Vector3, target: Vector3): Vector3
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local way = target - origin
	if way.Magnitude < 0.1 then
		return target
	end
	local hit = workspace:Raycast(origin, way + way.Unit * 4, params)
	return if hit then hit.Position else target
end

local function weaponTip(player: Player): Vector3?
	local character = player.Character
	local weapon = character and character:FindFirstChild("Arma")
	local tip = weapon and weapon:FindFirstChild("Ponta") :: BasePart?
	return if tip then tip.Position else handPosition(player)
end

local function fireball(player: Player, target: Vector3)
	local F = Config.Fireball
	local profile, stats = Profiles.get(player), statsFor(player, "fire")
	if not profile or not stats then
		return
	end
	local range, radius, damage = stats.Range, stats.Radius, stats.Damage
	local level = Shop.level(profile, "fire", "Damage")
	local origin = weaponTip(player)
	if not origin or not valid(target) or (target - origin).Magnitude < 1 then
		return
	end
	if not ready(player, "fire", stats.Cooldown) then
		return
	end
	startRound()
	-- além do alcance, a bola estoura no fim do caminho
	local way = target - origin
	if way.Magnitude > range then
		target = origin + way.Unit * range
	end
	local travel = (firstHit(origin, target) - origin).Magnitude / F.Speed
	local mine = generation
	event:FireAllClients("fireball", player, origin, firstHit(origin, target), travel, radius)
	task.delay(travel, function()
		if mine ~= generation then
			return
		end
		local started = os.clock()
		-- olha de novo: o obstáculo pode ter caído enquanto a bola voava
		local impact = firstHit(origin, target)
		local breaks = Spells.fireball(impact, damage, radius, level)
		credit(player)
		event:FireAllClients("burst", impact, radius, trim(breaks), Structures.percent())
		report("bola de fogo", breaks, started)
	end)
end

local function slash(player: Player, target: Vector3, charged: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not valid(target) then
		return
	end
	local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
	if flat.Magnitude < 1 then
		return
	end
	local stats = statsFor(player, "slash")
	if not stats then
		return
	end
	local key, cooldown = "slash", stats.Cooldown
	if charged then
		key, cooldown = "charged", stats.Cooldown * 6
	end
	if not ready(player, key, cooldown) then
		return
	end
	startRound()
	local started = os.clock()
	local a, b, breaks = Spells.slash(root.Position, flat.Unit, charged, stats)
	credit(player)
	event:FireAllClients(
		"slash",
		a,
		b,
		charged,
		trim(breaks),
		Structures.percent(),
		player,
		stats.Radius * (if charged then 1.6 else 1)
	)
	report(if charged then "corte carregado" else "corte", breaks, started)
end

local function bolt(player: Player, target: Vector3)
	local stats = statsFor(player, "bolt")
	local from = weaponTip(player)
	if not stats or not from or not valid(target) or not ready(player, "bolt", stats.Cooldown) then
		return
	end
	target = withinRange(from, target, stats.Range)
	startRound()
	local mine = generation
	event:FireAllClients("charge", player, stats.Radius)
	task.delay(Config.Bolt.Warning, function()
		if mine ~= generation then
			return
		end
		local origin = weaponTip(player)
		if not origin then
			return
		end
		local started = os.clock()
		local points, cracks, breaks = Spells.bolt(origin, firstHit(origin, target), stats)
		credit(player)
		event:FireAllClients("bolt", points, cracks, trim(breaks), Structures.percent(), stats.Radius)
		report("raio", breaks, started)
	end)
end

local function flatDirection(from: Vector3, target: Vector3): Vector3?
	local way = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
	return if way.Magnitude < 1 then nil else way.Unit
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function hurricane(player: Player, target: Vector3)
	local root = rootOf(player)
	if not root or not valid(target) then
		return
	end
	local direction = flatDirection(root.Position, target)
	local stats = statsFor(player, "hurricane")
	if not stats or not direction or not ready(player, "hurricane", stats.Cooldown) then
		return
	end
	startRound()
	casts += 1
	local id = tostring(casts)
	local start = Ground.surface(root.Position + direction * 14)
	local mine = generation
	local total, slowest = 0, 0
	event:FireAllClients("tornado", id, start, direction, stats.Range / Config.Hurricane.Speed, player, stats.Radius)
	task.spawn(function()
		local last = os.clock()
		Storms.hurricane(start, direction, stats, function()
			last = os.clock()
			return mine == generation
		end, function(breaks)
			credit(player)
			total += #breaks
			slowest = math.max(slowest, os.clock() - last)
			event:FireAllClients("step", trim(breaks), Structures.percent())
		end)
		event:FireAllClients("tornadoEnd", id)
		print(
			`[cataclismo] furacão: {total} destroços, {Structures.percent()}% destruído, `
				.. `passo mais lento {math.round(slowest * 1000)} ms`
		)
	end)
end

local function lance(player: Player, target: Vector3)
	local root = rootOf(player)
	if not root or not valid(target) or not flatDirection(root.Position, target) then
		return
	end
	local stats = statsFor(player, "lance")
	if not stats or not ready(player, "lance", stats.Cooldown) then
		return
	end
	startRound()
	lanceAim[player] = target
	local mine = generation
	event:FireAllClients("channel", player, stats.Radius)
	task.delay(Config.Lance.Channel, function()
		local total, started = 0, false
		local way = Vector3.new(0, 0, -1)
		Storms.lance(function()
			local current = rootOf(player)
			return if current then current.Position else nil
		end, function()
			local current, aimed = rootOf(player), lanceAim[player]
			if current and aimed then
				way = flatDirection(current.Position, aimed) or way
			end
			return way
		end, stats, function()
			return mine == generation and player.Parent ~= nil
		end, function(angle, breaks)
			credit(player)
			total += #breaks
			event:FireAllClients(
				if started then "beam" else "beamStart",
				player,
				angle,
				trim(breaks),
				Structures.percent(),
				Vector2.new(stats.Range, stats.Radius)
			)
			started = true
		end)
		lanceAim[player] = nil
		event:FireAllClients("beamEnd", player)
		print(`[cataclismo] lança: {total} destroços, {Structures.percent()}% destruído`)
	end)
end

local WEAPONS: { [string]: string } = {
	fire = "Cajado",
	bolt = "CajadoRaio",
	hurricane = "CajadoVento",
	slash = "Armas",
	meteor = "CajadoMeteoro",
	lance = "Lanca",
}

local function send(player: Player, message: string?)
	local profile = Profiles.get(player)
	if profile then
		event:FireClient(player, "profile", profile, message)
	end
end

-- a arma fica na mão enquanto a magia dela está escolhida
local function equip(player: Player, spell: string)
	local character = player.Character
	if not character then
		return
	end
	local wanted = WEAPONS[spell]
	local current = character:FindFirstChild("Arma")
	if current then
		if current:GetAttribute("Magia") == spell then
			return
		end
		current:Destroy()
	end
	if not wanted then
		return
	end
	local hand = (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	if not hand then
		return
	end
	local source = ServerStorage:WaitForChild(wanted)
	local sword = source:Clone() :: Model
	sword.Name = "Arma"
	sword:SetAttribute("Magia", spell)
	sword.PrimaryPart = sword:FindFirstChild("Punho") :: BasePart
	-- lâmina para a frente, a partir da mão
	local drop = if hand.Name == "Right Arm" then -1 else 0
	sword:PivotTo(hand.CFrame * CFrame.new(0, drop, 0) * CFrame.Angles(math.rad(-90), 0, 0))
	for _, item in sword:GetDescendants() do
		if item:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand
			weld.Part1 = item
			weld.Parent = item
		end
	end
	sword.Parent = character
end

local function teleport()
	local spawnLocation = map:FindFirstChild("Spawn") :: BasePart?
	for _, player in Players:GetPlayers() do
		if player.Character and spawnLocation then
			player.Character:PivotTo(spawnLocation.CFrame + Vector3.new(0, 4, 0))
		end
	end
end

local function reset()
	if os.clock() - lastReset < 2 then
		return
	end
	lastReset = os.clock()
	generation += 1
	local started = os.clock()
	Ground.reset()
	Structures.reset()
	newRound()
	event:FireAllClients("reset")
	teleport()
	print(`[cataclismo] reset em {math.round((os.clock() - started) * 1000)} ms`)
end

local function hasPass(player: Player): boolean
	return player:GetAttribute("Passe") == true or Config.PassOwned
end

local lastTravel = 0
-- qualquer jogador troca a cidade do servidor
local function travel(player: Player, id: unknown)
	if not Cities.allowed(id, hasPass(player)) or id == city.id or os.clock() - lastTravel < 4 then
		return
	end
	lastTravel = os.clock()
	generation += 1
	local started = os.clock()
	event:FireAllClients("reset")
	loadCity(Cities.find(id) :: Cities.City)
	newRound()
	workspace:SetAttribute("RoundBest", nil)
	teleport()
	print(`[cataclismo] cidade {city.name} carregada em {math.round((os.clock() - started) * 1000)} ms`)
end

-- só no Studio: liga o passe nesta sessão, sem compra real
local function simulatePass(player: Player)
	local profile = Profiles.get(player)
	if not RunService:IsStudio() or not profile or hasPass(player) then
		return
	end
	player:SetAttribute("Passe", true)
	local granted = Shop.grantPass(profile)
	Profiles.changed(player)
	send(player, if granted then "Passe simulado: Cajado do Meteoro entregue" else "Passe simulado")
end

action.OnServerEvent:Connect(function(player, kind: unknown, value: unknown, extra: unknown)
	local profile = Profiles.get(player)
	if not profile or type(kind) ~= "string" then
		return
	end
	if kind == "hello" then
		send(player)
		return
	elseif kind == "buyWeapon" or kind == "upgrade" then
		local bought, message
		if kind == "buyWeapon" then
			bought, message = Shop.buyWeapon(profile, value, hasPass(player))
		else
			bought, message = Shop.buyUpgrade(profile, value, extra)
		end
		if bought then
			Profiles.changed(player)
			print(`[cataclismo] compra: {message}, saldo {profile.money}`)
		end
		send(player, message)
		return
	end
	if kind == "travel" then
		travel(player, value)
		return
	elseif kind == "simulatePass" then
		simulatePass(player)
		return
	end
	-- cada magia exige a arma dela
	if Shop.find(kind) and not Shop.owns(profile, kind) then
		return
	end
	if kind == "fire" and typeof(value) == "Vector3" then
		fireball(player, value)
	elseif kind == "meteor" and typeof(value) == "Vector3" then
		meteor(player, value)
	elseif kind == "slash" and typeof(value) == "Vector3" then
		slash(player, value, extra == true)
	elseif kind == "bolt" and typeof(value) == "Vector3" then
		bolt(player, value)
	elseif kind == "hurricane" and typeof(value) == "Vector3" then
		hurricane(player, value)
	elseif kind == "lance" and typeof(value) == "Vector3" then
		lance(player, value)
	elseif kind == "aim" and typeof(value) == "Vector3" then
		if lanceAim[player] and valid(value) then
			lanceAim[player] = value
		end
	elseif kind == "select" and typeof(value) == "string" and Shop.owns(profile, value) then
		equip(player, value)
	elseif kind == "reset" then
		reset()
	end
end)

newRound()
Profiles.start(send)
workspace:SetAttribute("CataReady", true)

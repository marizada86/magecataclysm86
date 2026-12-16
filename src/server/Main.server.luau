--!strict
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local Boots = require(script.Parent:WaitForChild("Boots"))
local Records = require(script.Parent:WaitForChild("Records"))
local Wall = require(script.Parent:WaitForChild("Wall"))
local Ranking = require(shared_:WaitForChild("Ranking"))
local Store = require(shared_:WaitForChild("Store"))
local Shop = require(shared_:WaitForChild("Shop"))
local Wardrobe = require(script.Parent:WaitForChild("Wardrobe"))
local WeaponStats = require(shared_:WaitForChild("WeaponStats"))
local Cities = require(shared_:WaitForChild("Cities"))
local Run = require(shared_:WaitForChild("Run"))
local Movement = require(shared_:WaitForChild("Movement"))
local Daily = require(shared_:WaitForChild("Daily"))
local Achievements = require(shared_:WaitForChild("Achievements"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Lang = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Lang"))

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
	Wall.fit(city.half, Config.Map.MinY)
	workspace:SetAttribute("City", city.id)
end
loadCity(city)

local generation = 0 -- um reset cancela meteoros em voo
local lastCast: { [Player]: { [string]: number } } = {}
local lastReset = 0
local lanceAim: { [Player]: Vector3 } = {}
local casts = 0

-- "menu", "run", "desafio", "diario" ou "treino"; a run é de um jogador só
local mode = "menu"
local runner: Player? = nil
local run: Run.State? = nil
local bestRuns: { [string]: number } = {} -- uma para Jogar e uma por arma de desafio

local function racing(): boolean
	return mode == "run" or mode == "desafio" or mode == "diario"
end

local function category(): string
	if mode == "diario" and run then
		return `diario{run.day}`
	end
	return if mode == "desafio" and run then run.profile.weapons[1] else mode
end

-- três trechos rápidos demais na mesma fase tiram o tempo do ranking
local strikes = 0
local sample: { at: number, position: Vector3 }? = nil

local function group(item: Instance)
	if item:IsA("BasePart") then
		item.CollisionGroup = "Jogadores"
	end
end

-- corrida e pulo vêm do perfil; o planar é feito no cliente, que controla o corpo
local function applyMovement(player: Player)
	local profile = Profiles.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not profile or not humanoid then
		return
	end
	humanoid.WalkSpeed = Movement.Stats.speed.Speed[Shop.level(profile, "speed", "Speed")]
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = if Shop.hasItem(profile, "boots")
		then Movement.Stats.boots.Jump[Shop.level(profile, "boots", "Jump")]
		else Movement.BaseJump
	Boots.apply(character :: Model, Shop.hasItem(profile, "boots"))
	Wardrobe.apply(player)
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		sample = nil
		task.spawn(function()
			character:WaitForChild("Humanoid", 10)
			-- os pés podem chegar depois do humanoide
			if not player:HasAppearanceLoaded() then
				player.CharacterAppearanceLoaded:Wait()
			end
			applyMovement(player)
		end)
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
local function credit(player: Player, at: Vector3?)
	local amount = Shop.earn(city.id, Structures.take())
	local lives = Structures.damaged()
	if #lives > 0 then
		event:FireAllClients("life", lives)
	end
	if amount > 0 then
		event:FireClient(player, "gain", at or (lives[1] and lives[1].position), amount)
		earned[player] = (earned[player] or 0) + amount
		pay(player, amount)
	end
end

Players.PlayerRemoving:Connect(function(player)
	earned[player] = nil
end)

local function newRound()
	table.clear(earned)
	strikes, sample = 0, nil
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

local function send(player: Player, message: string?)
	local profile = Profiles.get(player)
	if profile then
		applyMovement(player)
		event:FireClient(player, "profile", profile, message)
	end
end

local function setMode(value: string)
	mode = value
	workspace:SetAttribute("Runner", if runner then runner.UserId else nil)
	workspace:SetAttribute("Mode", value)
end

-- o que o cliente precisa saber da run
local function publishRun()
	local state = run
	workspace:SetAttribute("Phase", if state then state.index else nil)
	workspace:SetAttribute("PhaseDone", state ~= nil and state.waiting)
	workspace:SetAttribute("RunDone", state ~= nil and state.done)
	workspace:SetAttribute("RunValid", state == nil or state.valid)
	workspace:SetAttribute("RunTotal", if state then Run.total(state) else 0)
	workspace:SetAttribute("RunBest", bestRuns[category()])
	workspace:SetAttribute("Challenge", if (mode == "desafio" or mode == "diario") and state then state.profile.weapons[1] else nil)
	workspace:SetAttribute("Phases", if state then #state.phases else nil)
end

-- o muro mostra o modo e a arma em jogo; fora deles, o do Jogar
local function boardCategory(): string
	return if (mode == "desafio" or mode == "diario") and run then category() else "jogar"
end

-- apoiador aparece com selo e cor; a posição é a mesma
local function decorate(rows: { Records.Row }): { Records.Row }
	for _, row in rows do
		local player = Players:GetPlayerByUserId(row.id)
		if player and player:GetAttribute("Apoiador") then
			row.title, row.color = "★", Color3.fromRGB(255, 214, 90)
		end
	end
	return rows
end

local function publishBoard()
	local category_, scope = boardCategory(), city.id
	local phase, total = Ranking.board(category_, scope), Ranking.board(category_, "run")
	local state = run
	local weapon = if category_ == "jogar" or not state then nil else Shop.find(state.profile.weapons[1])
	for _, player in Players:GetPlayers() do
		event:FireClient(player, "board", {
			title = if not weapon
				then "{wall.play}"
				else Lang.key(if mode == "diario" then "wall.daily" else "wall.challenge", weapon.name),
			weapon = if weapon then weapon.id else nil,
			phaseName = city.name,
			phase = decorate(Records.top(phase)),
			run = decorate(Records.top(total)),
			myPhase = Records.best(phase, player),
			myRun = Records.best(total, player),
			phasePosition = Records.position(phase, player),
			runPosition = Records.position(total, player),
			single = mode == "diario", -- uma cidade só: um quadro basta
		})
	end
end

local function loadBoards()
	publishBoard()
	for _, scope in { city.id, "run" } do
		Records.refresh(Ranking.board(boardCategory(), scope), publishBoard)
	end
end

-- prêmio de quem joga, com aviso na tela na primeira vez
local function award(player: Player, event_: string, info: Achievements.Info)
	for _, prize in Achievements.unlocks(event_, info) do
		if Wardrobe.grant(player, prize.slot, prize.id) then
			local item = Store.find(prize.slot, prize.id) :: Store.Item
			event:FireClient(player, "toast", Lang.key("msg.achievement", item.name))
			print(`[cataclismo] prêmio: {Lang.translate(item.name, "pt")}`)
		end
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
	local key = city.id .. " " .. category()
	best[key] = math.min(best[key] or math.huge, seconds)
	workspace:SetAttribute("RoundBest", best[key])
	local stars = Rules.stars(seconds, city.three, city.two)
	workspace:SetAttribute("RoundStars", stars)
	local bonus = Shop.finishBonus(city.id, stars)
	for player in earned do
		pay(player, bonus)
	end
	workspace:SetAttribute("RoundBonus", bonus)
	workspace:SetAttribute("RoundTime", seconds)
	local state, player = run, runner
	-- o quadro da fase vale mesmo com a run já fora do ranking por reinício
	local ranked = racing() and player ~= nil and not Config.TestArsenal and strikes < 3
	if ranked and player then
		local board = Ranking.board(boardCategory(), city.id)
		Records.submit(board, player, seconds)
		local place = tonumber(string.match(Records.position(board, player) or "", "^%d+"))
		if place and place <= Ranking.Size and Wardrobe.grant(player, "win", "podio") then
			event:FireClient(player, "toast", Lang.key("msg.achievement", "{win.podio}"))
			print("[cataclismo] prêmio: Chuva de Estrelas (top 10)")
		end
	end
	if racing() and state and player and Run.finish(state, seconds) then
		Progress.step(player, 3)
		award(player, "phase", { stars = stars })
		if state.done then
			Progress.step(player, 4)
			award(player, "finish", { mode = mode })
			if state.day then
				award(player, "daily", { days = Progress.daily(player, state.day) })
			end
		end
		if state.done and state.valid then
			local key_ = category()
			bestRuns[key_] = math.min(bestRuns[key_] or math.huge, Run.total(state))
			Records.submit(Ranking.board(boardCategory(), "run"), player, Run.total(state))
		end
		publishRun()
		publishBoard()
		local kept = if mode == "desafio" then "{msg.cleared}" else "{msg.clearedKeep}" -- upgrades mantidos nos dois
		send(player, if state.done then "{msg.runDone}" else kept)
	end
	print(`[cataclismo] rodada {key}: {math.round(seconds * 10) / 10} s`)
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
		credit(player, target)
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
		credit(player, impact)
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
		key, cooldown = "charged", stats.Cooldown * Config.Slash.ChargedFactor
	end
	if not ready(player, key, cooldown) then
		return
	end
	startRound()
	local started = os.clock()
	local a, b, breaks = Spells.slash(root.Position, flat.Unit, charged, stats)
	credit(player, a:Lerp(b, 0.4))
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
		credit(player, points[2])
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
			scoreRound()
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
			scoreRound()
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

-- a arma fica na mão enquanto a magia dela está escolhida
local function equip(player: Player, spell: string)
	local character = player.Character
	if not character then
		return
	end
	local wanted = WEAPONS[spell]
	local current = character:FindFirstChild("Arma")
	local style = player:GetAttribute("Conjunto") or "aprendiz"
	if current then
		if current:GetAttribute("Magia") == spell and current:GetAttribute("Conjunto") == style then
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
	sword:SetAttribute("Conjunto", style)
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
	Wardrobe.weapon(player, sword, spell)
	sword.Parent = character
end

local function teleport()
	sample = nil
	local spawnLocation = map:FindFirstChild("Spawn") :: BasePart?
	for _, player in Players:GetPlayers() do
		if player.Character and spawnLocation then
			player.Character:PivotTo(spawnLocation.CFrame + Vector3.new(0, 4, 0))
		end
	end
end

-- salta na direção do alvo e pousa em cima do que houver lá, nunca dentro
local function blink(player: Player, target: Vector3)
	local profile = Profiles.get(player)
	local root = rootOf(player)
	if not profile or not root or not Shop.hasItem(profile, "teleport") or not valid(target) then
		return
	end
	local stats = Movement.Stats.teleport
	if not ready(player, "blink", stats.Cooldown[Shop.level(profile, "teleport", "Cooldown")]) then
		return
	end
	local from = root.Position
	local x, z = Movement.blink(
		from.X,
		from.Z,
		target.X,
		target.Z,
		stats.Range[Shop.level(profile, "teleport", "Range")],
		city.half
	)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(Vector3.new(x, Config.Map.MaxY, z), Vector3.yAxis * -400, params)
	if not hit then
		return
	end
	local goal = hit.Position + Vector3.new(0, 3.5, 0)
	local character = player.Character :: Model
	character:PivotTo(CFrame.new(goal) * root.CFrame.Rotation)
	sample = nil -- o salto é do servidor
	root.AssemblyLinearVelocity = Vector3.zero
	event:FireAllClients("blink", player, from, goal)
end

-- reconstrói a cidade onde se está
local function clearCity()
	generation += 1
	Ground.reset()
	Structures.reset()
	newRound()
	table.clear(lastCast)
	event:FireAllClients("reset")
	teleport()
end

local function goTo(id: string)
	generation += 1
	event:FireAllClients("reset")
	local started = os.clock()
	loadCity(Cities.find(id) :: Cities.City)
	newRound()
	table.clear(lastCast)
	workspace:SetAttribute("RoundBest", best[id .. " " .. category()])
	teleport()
	loadBoards()
	print(`[cataclismo] cidade {Lang.translate(city.name, "pt")} carregada em {math.round((os.clock() - started) * 1000)} ms`)
end

local function reset(player: Player)
	if os.clock() - lastReset < 2 then
		return
	end
	lastReset = os.clock()
	local state = run
	if racing() then
		if player ~= runner or not state or not Run.restart(state) then
			return
		end
		Profiles.changed(player)
		publishRun()
		send(player, "{msg.restarted}")
	end
	clearCity()
end

local function start(player: Player, chosen: string, profile: Shop.Profile, phases: { string }?, day: number?)
	if Config.TestArsenal then
		profile.money = 100000
	end
	local state = Run.new(profile, phases)
	state.day = day
	state.valid = not Config.TestArsenal
	run, runner = state, player
	Profiles.set(player, profile)
	setMode(chosen)
	goTo(Run.city(state))
	publishRun()
	loadBoards()
	local weapon = Shop.find(profile.weapons[1]) :: Shop.Weapon
	send(player, if chosen == "run" then "{msg.start}" else Lang.key("msg.challenge", weapon.name))
end

local function play(player: Player)
	if mode == "menu" then
		start(player, "run", Shop.newProfile())
	end
end

local function challenge(player: Player, id: unknown)
	local profile = Shop.challengeProfile(id)
	if mode == "menu" and profile then
		start(player, "desafio", profile)
	end
end

local function daily(player: Player)
	local day = Daily.day(workspace:GetServerTimeNow())
	local weapon, place = Daily.pick(day)
	local profile = Shop.challengeProfile(weapon)
	if mode == "menu" and profile then
		start(player, "diario", profile, { place }, day)
	end
end

-- quem chega pela primeira vez já cai jogando
local function welcome(player: Player)
	if not Progress.firstVisit(player) then
		return
	end
	if not player.Character then
		player.CharacterAdded:Wait()
	end
	task.wait(1)
	if mode == "menu" and player.Parent and #Players:GetPlayers() == 1 then
		start(player, "run", Shop.newProfile())
		event:FireClient(player, "toast", "{msg.welcome}")
	end
end

-- tudo liberado para experimentar, sem ranking
local function train(player: Player)
	if mode ~= "menu" then
		return
	end
	local profile = Shop.newProfile()
	profile.money = 1000000
	for _, item in Shop.Weapons do
		if not Shop.owns(profile, item.id) then
			table.insert(profile.weapons, item.id)
		end
	end
	for _, item in Shop.Movement do
		if not Shop.hasItem(profile, item.id) then
			table.insert(profile.items, item.id)
		end
	end
	run, runner = nil, player
	Profiles.set(player, profile)
	setMode("treino")
	goTo("vila")
	publishRun()
	send(player, "{msg.practice}")
end

local function menu(player: Player)
	if mode == "menu" or player ~= runner then
		return
	end
	run, runner = nil, nil
	Profiles.set(player, Shop.newProfile())
	setMode("menu")
	goTo("vila")
	publishRun()
	send(player)
end

local function nextPhase(player: Player)
	local state = run
	if not racing() or player ~= runner or not state or not Run.advance(state) then
		return
	end
	goTo(Run.city(state))
	publishRun()
	send(player, Lang.key("msg.phase", state.index, city.name))
end

-- quem joga sai: o servidor volta ao menu
Players.PlayerRemoving:Connect(function(player)
	if player == runner then
		run, runner = nil, nil
		setMode("menu")
		goTo("vila")
		publishRun()
	end
end)

local lastTravel = 0
local function travel(player: Player, id: unknown)
	if mode ~= "treino" or player ~= runner or id == city.id or os.clock() - lastTravel < 4 then
		return
	end
	local wanted = Cities.find(id)
	if wanted then
		lastTravel = os.clock()
		goTo(wanted.id)
	end
end

-- a arma na mão troca de cara junto com o conjunto
local function redress(player: Player)
	local weapon = player.Character and player.Character:FindFirstChild("Arma")
	if weapon then
		equip(player, weapon:GetAttribute("Magia") :: string)
	end
end

action.OnServerEvent:Connect(function(player, kind: unknown, value: unknown, extra: unknown)
	local profile = Profiles.get(player)
	if not profile or type(kind) ~= "string" then
		return
	end
	-- uma prévia não entra em jogo
	if kind == "play" or kind == "challenge" or kind == "daily" or kind == "train" then
		Wardrobe.revert(player)
	end
	if kind == "language" and (value == "en" or value == "pt") then
		player:SetAttribute("Idioma", value)
		Progress.language(player, value :: string)
	elseif kind == "hello" then
		send(player)
		publishBoard()
		task.spawn(welcome, player)
	elseif kind == "play" then
		play(player)
	elseif kind == "daily" then
		daily(player)
	elseif kind == "challenge" then
		challenge(player, value)
	elseif kind == "train" then
		train(player)
	elseif kind == "menu" then
		menu(player)
	elseif kind == "next" then
		nextPhase(player)
	elseif kind == "travel" then
		travel(player, value)
	elseif kind == "select" and typeof(value) == "string" and Shop.owns(profile, value) then
		equip(player, value)
	elseif kind == "wear" then
		if Wardrobe.choose(player, value, extra) and value == "set" then
			redress(player)
		end
	elseif kind == "wearEnd" then
		Wardrobe.revert(player)
		redress(player)
	elseif kind == "buy" then
		if Wardrobe.buy(player, value, extra) then
			redress(player)
			publishBoard()
		end
	end
	-- daqui para baixo, só quem está jogando
	if player ~= runner or mode == "menu" then
		return
	end
	if kind == "buyWeapon" or kind == "buyItem" or kind == "upgrade" then
		local bought, message
		if kind == "buyWeapon" then
			bought, message = Shop.buyWeapon(profile, value)
		elseif kind == "buyItem" then
			bought, message = Shop.buyItem(profile, value)
		else
			bought, message = Shop.buyUpgrade(profile, value, extra)
		end
		if bought then
			Profiles.changed(player)
			print(`[cataclismo] compra: {Lang.translate(message, "pt")}, saldo {profile.money}`)
		end
		send(player, message)
		return
	elseif kind == "reset" then
		reset(player)
		return
	elseif kind == "blink" then
		-- mover-se vale também entre as fases
		if typeof(value) == "Vector3" then
			blink(player, value)
		end
		return
	end
	-- entre fases não se ataca; cada magia exige a arma dela
	if (run and run.waiting) or (Shop.find(kind) and not Shop.owns(profile, kind)) then
		return
	end
	if Shop.find(kind) then
		Progress.step(player, 2)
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
	end
end)

-- o cliente controla o próprio corpo: o servidor confere a velocidade durante a fase
task.spawn(function()
	while true do
		task.wait(1)
		local player, state = runner, run
		local character = player and player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local running = workspace:GetAttribute("RoundStart") ~= nil and workspace:GetAttribute("RoundTime") == nil
		if not racing() or not state or not root or not humanoid or not running then
			sample = nil
			continue
		end
		local now, position = os.clock(), root.Position
		local previous = sample
		sample = { at = now, position = position }
		if not previous then
			continue
		end
		local flat = Vector3.new(position.X - previous.position.X, 0, position.Z - previous.position.Z)
		if Ranking.tooFast(flat.Magnitude, now - previous.at, humanoid.WalkSpeed) then
			strikes += 1
			if strikes == 3 then
				state.valid = false
				publishRun()
				warn("[cataclismo] velocidade impossível: fase fora do ranking")
			end
		end
	end
end)

newRound()
setMode("menu")
Wardrobe.start()
Progress.start()
Profiles.start(send)
workspace:SetAttribute("CataReady", true)

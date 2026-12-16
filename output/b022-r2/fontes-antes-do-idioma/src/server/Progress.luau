--!strict
-- O que fica de uma sessão para a outra (primeira visita, dias jogados) e o funil.
local AnalyticsService = game:GetService("AnalyticsService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Progress = {}

type Data = { visited: boolean, days: { number } }
local data: { [Player]: Data } = {}
local reached: { [Player]: { [number]: boolean } } = {}
local STEPS = { "Entrou", "Primeiro golpe", "Fechou uma fase", "Fechou uma run" }

-- no Studio nada é gravado: cada teste conta como primeira visita
local store: DataStore? = nil
if not RunService:IsStudio() then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("MC86_progress_1")
	end)
	store = if ok then result else nil
end

local function save(player: Player)
	local saved, mine = store, data[player]
	if saved and mine then
		local ok, problem = pcall(function()
			saved:SetAsync(tostring(player.UserId), mine)
		end)
		if not ok then
			warn(`[cataclismo] progresso não salvo: {problem}`)
		end
	end
end

function Progress.step(player: Player, step: number)
	local done = reached[player]
	if not done or done[step] then
		return
	end
	done[step] = true
	task.spawn(pcall, AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, player, step, STEPS[step])
end

local function load(player: Player)
	reached[player] = {}
	Progress.step(player, 1)
	local mine: Data = { visited = false, days = {} }
	local saved = store
	if saved then
		local ok, found = pcall(function()
			return saved:GetAsync(tostring(player.UserId))
		end)
		if not ok then
			-- sem leitura, não trata como novato nem grava por cima
			mine.visited = true
		elseif type(found) == "table" then
			mine.visited = found.visited == true
			mine.days = if type(found.days) == "table" then found.days else {}
		end
	end
	if player.Parent then
		data[player] = mine
	end
end

-- espera a leitura e diz, uma única vez, se é a primeira visita
function Progress.firstVisit(player: Player): boolean
	local limit = os.clock() + 10
	while not data[player] and player.Parent and os.clock() < limit do
		task.wait(0.1)
	end
	local mine = data[player]
	if not mine or mine.visited then
		return false
	end
	mine.visited = true
	task.spawn(save, player)
	return true
end

-- quantos dias diferentes de desafio já foram fechados
function Progress.daily(player: Player, day: number): number
	local mine = data[player]
	if not mine then
		return 0
	end
	if not table.find(mine.days, day) then
		table.insert(mine.days, day)
		while #mine.days > 10 do
			table.remove(mine.days, 1)
		end
		task.spawn(save, player)
	end
	return #mine.days
end

function Progress.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		data[player], reached[player] = nil, nil
	end)
end

return Progress

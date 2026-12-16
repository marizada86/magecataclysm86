--!strict
-- Quadros de tempos. Vivem na sessão; publicado, também no OrderedDataStore.
-- No Studio nada é gravado, para teste nunca entrar no ranking de verdade.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ranking = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Ranking"))

local Records = {}

local boards: { [string]: { Ranking.Entry } } = {}
local known: { [string]: { [number]: number } } = {} -- melhor tempo de cada jogador conhecido
local SCAN = 100 -- até onde se procura a posição nos tempos gravados
local full: { [string]: boolean } = {} -- há mais tempos gravados do que os lidos
local names: { [number]: string } = {}
local readAt: { [string]: number } = {}

local function list(board: string): { Ranking.Entry }
	boards[board] = boards[board] or {}
	return boards[board]
end

local function remember(board: string, id: number, ms: number)
	known[board] = known[board] or {}
	known[board][id] = math.min(known[board][id] or math.huge, ms)
end

local function store(board: string): OrderedDataStore?
	if RunService:IsStudio() then
		return nil
	end
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, board)
	return if ok then result else nil
end

-- não espera a gravação: é chamado no meio de um golpe
function Records.submit(board: string, player: Player, seconds: number)
	local ms = math.floor(seconds * 1000 + 0.5)
	local id = player.UserId
	names[id] = player.DisplayName
	Ranking.insert(list(board), id, ms)
	remember(board, id, ms)
	local saved = store(board)
	if saved then
		task.spawn(function()
			local ok, problem = pcall(saved.UpdateAsync, saved, tostring(id), function(old: number?)
				return if old == nil or ms < old then ms else nil
			end)
			if not ok then
				warn(`[cataclismo] ranking não gravado: {problem}`)
			end
		end)
	end
end

-- traz os tempos gravados, no máximo uma vez por minuto por quadro
function Records.refresh(board: string, done: () -> ())
	local saved = store(board)
	if not saved or os.clock() - (readAt[board] or -math.huge) < 60 then
		return
	end
	readAt[board] = os.clock()
	task.spawn(function()
		-- o tempo de quem está aqui, mesmo que esteja longe do topo
		for _, player in Players:GetPlayers() do
			local got, own = pcall(saved.GetAsync, saved, tostring(player.UserId))
			if got and own then
				remember(board, player.UserId, own)
			end
		end
		local ok, pages = pcall(saved.GetSortedAsync, saved, true, SCAN)
		if not ok then
			done()
			return
		end
		full[board] = not pages.IsFinished
		for index, item in pages:GetCurrentPage() do
			local id = tonumber(item.key)
			if id then
				remember(board, id, item.value)
			end
			if id and index <= Ranking.Size then
				if not names[id] then
					local found, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
					names[id] = if found then name else "?"
				end
				Ranking.insert(list(board), id, item.value)
			end
		end
		done()
	end)
end

export type Row = { id: number, name: string, ms: number, title: string?, color: Color3? }

function Records.top(board: string): { Row }
	local rows = {}
	for _, entry in list(board) do
		table.insert(rows, { id = entry.id, name = names[entry.id] or "?", ms = entry.ms })
	end
	return rows
end

function Records.best(board: string, player: Player): number?
	return known[board] and known[board][player.UserId]
end

-- a posição escrita no muro; além do que se leu, "100º+"
function Records.position(board: string, player: Player): string?
	local place = known[board] and Ranking.position(known[board], player.UserId)
	if not place then
		return nil
	end
	return if full[board] and place > SCAN then `{SCAN}º+` else `{place}º`
end

return Records

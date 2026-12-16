--!strict
-- Regras do ranking, sem serviços do Roblox para testar fora do Studio.
local Ranking = {}

-- mudança de balanceamento abre outra temporada, com quadros novos
Ranking.Season = 3
Ranking.Size = 10

export type Entry = { id: number, ms: number }

-- category é "jogar" ou a arma do desafio; scope é a cidade ou "run"
function Ranking.board(category: string, scope: string): string
	return `MC86_s{Ranking.Season}_{category}_{scope}`
end

-- um tempo por jogador, do menor para o maior; diz se o quadro mudou
function Ranking.insert(list: { Entry }, id: number, ms: number): boolean
	for index, entry in list do
		if entry.id == id then
			if entry.ms <= ms then
				return false
			end
			table.remove(list, index)
			break
		end
	end
	local place = #list + 1
	for index, entry in list do
		if ms < entry.ms then
			place = index
			break
		end
	end
	if place > Ranking.Size then
		return false
	end
	table.insert(list, place, { id = id, ms = ms })
	list[Ranking.Size + 1] = nil
	return true
end

-- 1º é o menor tempo; times tem o melhor de cada jogador conhecido
function Ranking.position(times: { [number]: number }, id: number): number?
	local own = times[id]
	if not own then
		return nil
	end
	local place = 1
	for other, ms in times do
		if other ~= id and ms < own then
			place += 1
		end
	end
	return place
end

function Ranking.format(ms: number): string
	local tenths = math.floor(ms / 100 + 0.5)
	return string.format("%d:%02d.%d", tenths // 600, tenths // 10 % 60, tenths % 10)
end

-- andou mais que o personagem consegue? a folga cobre atraso de rede
function Ranking.tooFast(distance: number, seconds: number, walkSpeed: number): boolean
	return distance > (walkSpeed * 1.5 + 8) * seconds
end

return Ranking

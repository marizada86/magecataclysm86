--!strict
-- A run do modo Jogar: quatro fases, armas que ficam e upgrades que zeram.
-- Sem instâncias do Roblox, para ser testada fora do Studio.
local Run = {}

-- da menor cidade para a maior
Run.Phases = { "vila", "porto", "reino", "moderna" }

export type State = {
	index: number,
	phases: { string },
	day: number?, -- preenchido no desafio do dia
	times: { number },
	valid: boolean, -- reiniciar uma fase tira o tempo da run do ranking
	waiting: boolean, -- fase concluída, parada antes da próxima
	done: boolean,
	profile: any,
	snapshot: any, -- como o jogador entrou na fase
}

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end

function Run.new(profile: any, phases: { string }?): State
	return {
		index = 1,
		phases = phases or Run.Phases,
		day = nil,
		times = {},
		valid = true,
		waiting = false,
		done = false,
		profile = profile,
		snapshot = copy(profile),
	}
end

function Run.city(state: State): string
	return state.phases[state.index]
end

-- os upgrades zeram já aqui: o que se compra na parada vale para a fase seguinte
function Run.finish(state: State, seconds: number): boolean
	if state.waiting or state.done then
		return false
	end
	state.times[state.index] = seconds
	table.clear(state.profile.levels)
	state.waiting = true
	state.done = state.index == #state.phases
	return true
end

function Run.advance(state: State): boolean
	if not state.waiting or state.done then
		return false
	end
	state.index += 1
	state.waiting = false
	state.snapshot = copy(state.profile)
	return true
end

-- volta ao começo da fase, com o dinheiro e as compras de quando entrou
function Run.restart(state: State): boolean
	if state.waiting or state.done then
		return false
	end
	-- a tabela do perfil é a mesma que o servidor usa: repõe o conteúdo
	for key, item in copy(state.snapshot) do
		state.profile[key] = item
	end
	state.valid = false
	return true
end

function Run.total(state: State): number
	local total = 0
	for _, seconds in state.times do
		total += seconds
	end
	return total
end

return Run

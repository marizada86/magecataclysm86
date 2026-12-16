--!strict
-- O que se ganha jogando. Só aparência; quem guarda o que é seu é o guarda-roupa.
local Achievements = {}

export type Award = { slot: string, id: string }
export type Info = { mode: string?, stars: number?, days: number? }

Achievements.Days = 3 -- desafios do dia, em dias diferentes, para o rastro da aurora

-- "phase": fase fechada · "finish": run ou desafio completo · "daily": desafio do dia fechado
function Achievements.unlocks(event: string, info: Info): { Award }
	local result: { Award } = {}
	local function give(slot: string, id: string)
		table.insert(result, { slot = slot, id = id })
	end
	if event == "phase" then
		give("trail", "faiscas")
		if info.stars == 3 then
			give("win", "confete")
		end
	elseif event == "finish" and info.mode == "run" then
		give("trail", "veterano")
	elseif event == "finish" and info.mode == "desafio" then
		give("trail", "desafiante")
	elseif event == "daily" and (info.days or 0) >= Achievements.Days then
		give("trail", "aurora")
	end
	return result
end

return Achievements

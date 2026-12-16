--!strict
-- Desafio do dia: a mesma arma e a mesma cidade para todos, trocando à meia-noite UTC.
local Run = require("./Run")

local Daily = {}

Daily.Weapons = { "fire", "bolt", "hurricane", "slash", "meteor", "lance" }

function Daily.day(seconds: number): number
	return math.floor(seconds / 86400)
end

-- em 24 dias passam todas as duplas de arma e cidade
function Daily.pick(day: number): (string, string)
	local weapon = Daily.Weapons[day % #Daily.Weapons + 1]
	local city = Run.Phases[(day % #Daily.Weapons + day // #Daily.Weapons) % #Run.Phases + 1]
	return weapon, city
end

return Daily

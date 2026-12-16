--!strict
-- Português é o texto do jogo; aqui está o inglês. Sem instâncias, para testar fora do Studio.
local Lang = {}

Lang.EN = {
	-- menu e botões
	["Jogar"] = "Play",
	["Desafios"] = "Challenges",
	["DESAFIOS"] = "CHALLENGES",
	["Desafio do dia"] = "Daily challenge",
	["Treino"] = "Practice",
	["Skins"] = "Skins",
	["Voltar"] = "Back",
	["Loja"] = "Shop",
	["Loja (B)"] = "Shop (B)",
	["LOJA"] = "SHOP",
	["B fecha"] = "B closes",
	["Cidades"] = "Cities",
	["Cidades (C)"] = "Cities (C)",
	["Resetar"] = "Reset",
	["Resetar (R)"] = "Reset (R)",
	["Reiniciar fase"] = "Restart phase",
	["Som: ligado"] = "Sound: on",
	["Som: desligado"] = "Sound: off",
	["Tremor e clarões: sim"] = "Shake and flashes: on",
	["Tremor e clarões: não"] = "Shake and flashes: off",
	["Menu"] = "Menu",
	["Sair mesmo?"] = "Really leave?",
	["Teleporte"] = "Teleport",
	["Teleporte (Q)"] = "Teleport (Q)",
	["Toque no destino"] = "Tap the destination",
	["Armar corte gigante"] = "Arm giant slash",
	["Corte gigante: toque no alvo"] = "Giant slash: tap the target",
	["  1-6  armas"] = "  1-6  weapons",
	["  B  loja"] = "  B  shop",
	["  Q  teleporte"] = "  Q  teleport",
	["  C  cidades"] = "  C  cities",
	["  R  reiniciar"] = "  R  restart",
	["  M  som"] = "  M  sound",
	["T  tremor"] = "T  shake",

	-- dicas
	["Clique: bola de fogo do seu cajado"] = "Click: fireball from your staff",
	["Toque: bola de fogo do seu cajado"] = "Tap: fireball from your staff",
	["Clique onde o meteoro vai cair"] = "Click where the meteor will fall",
	["Toque onde o meteoro vai cair"] = "Tap where the meteor will fall",
	["Clique para cortar · segure para o gigante, que sai sozinho"] = "Click to slash · hold for the giant one, it releases itself",
	["Toque para cortar · segure o dedo para o gigante, que sai sozinho"] = "Tap to slash · keep holding for the giant one, it releases itself",
	["Clique no alvo: o raio sai do seu cajado"] = "Click the target: lightning leaves your staff",
	["Toque no alvo: o raio sai do seu cajado"] = "Tap the target: lightning leaves your staff",
	["Clique para soltar o furacão nessa direção"] = "Click to send the tornado that way",
	["Toque para soltar o furacão nessa direção"] = "Tap to send the tornado that way",
	["Clique e varra com o mouse"] = "Click and sweep with the mouse",
	["Toque e varra com o dedo"] = "Tap and sweep with your finger",
	["Carregado!"] = "Charged!",
	["Carregando..."] = "Charging...",
	["Fora do alcance"] = "Out of range",
	["Atire para começar"] = "Attack to start",
	["Clique numa construção para destruir · o Menu tem desafios e skins"] = "Click a building to destroy it · Menu has challenges and skins",
	["Outro mago está jogando neste servidor."] = "Another mage is playing in this server.",
	["Saia e entre de novo para ter um só seu."] = "Leave and rejoin to get one of your own.",

	-- armas, atributos, personagem
	["Fogo"] = "Fire",
	["Raio"] = "Bolt",
	["Furacão"] = "Tornado",
	["Espada"] = "Sword",
	["Meteoro"] = "Meteor",
	["Lança"] = "Lance",
	["Cajado do Fogo"] = "Fire Staff",
	["Cajado do Raio"] = "Lightning Staff",
	["Cajado do Vento"] = "Wind Staff",
	["Espada Mágica"] = "Magic Sword",
	["Cajado do Meteoro"] = "Meteor Staff",
	["Lança do Fim"] = "Lance of the End",
	["Armas"] = "Weapons",
	["Personagem"] = "Character",
	["Dano"] = "Damage",
	["Tamanho"] = "Size",
	["Alcance"] = "Range",
	["Recarga"] = "Cooldown",
	["Velocidade"] = "Speed",
	["Pulo"] = "Jump",
	["Planar (queda)"] = "Glide (fall)",
	["Corrida"] = "Running",
	["Botas de Hermes"] = "Hermes Boots",
	["máximo"] = "max",
	["ver upgrades"] = "see upgrades",

	-- cidades
	["Vila do Vale"] = "Valley Village",
	["Reino do Vale"] = "Valley Kingdom",
	["Cidade Moderna"] = "Modern City",
	["Porto na Neve"] = "Snow Harbor",
	["você está aqui"] = "you are here",
	["viajar"] = "travel",

	-- mensagens
	["Arma desconhecida"] = "Unknown weapon",
	["No desafio a arma é travada"] = "The weapon is locked in a challenge",
	["Você já tem essa arma"] = "You already own this weapon",
	["Dinheiro insuficiente"] = "Not enough money",
	["Item desconhecido"] = "Unknown item",
	["Você já tem esse item"] = "You already own this item",
	["Upgrade indisponível"] = "Upgrade unavailable",
	["Upgrade desconhecido"] = "Unknown upgrade",
	["Nível máximo"] = "Max level",
	["Treino: tudo liberado"] = "Practice: everything unlocked",
	["Fase 1: comece com a Bola de Fogo"] = "Phase 1: start with the Fireball",
	["Fase concluída: upgrades zerados"] = "Phase cleared: upgrades reset",
	["Fase concluída: upgrades zerados, armas mantidas"] = "Phase cleared: upgrades reset, weapons kept",
	["Fase reiniciada: esta run sai do ranking"] = "Phase restarted: this run leaves the ranking",
	["Run concluída"] = "Run complete",

	-- resultado
	["CIDADE DESTRUÍDA!"] = "CITY DESTROYED!",
	["RUN CONCLUÍDA!"] = "RUN COMPLETE!",
	["FASE CONCLUÍDA!"] = "PHASE CLEARED!",
	["DESAFIO DO DIA CONCLUÍDO!"] = "DAILY CHALLENGE COMPLETE!",
	["Upgrades zerados"] = "Upgrades reset",
	["Upgrades zerados, armas mantidas"] = "Upgrades reset, weapons kept",
	["Loja para comprar"] = "Shop to buy",
	["toque aqui para seguir"] = "tap here to continue",
	["B compra"] = "B to shop",
	["clique aqui para a próxima fase"] = "click here for the next phase",
	["clique para jogar de novo"] = "click to play again",
	["clique para voltar ao menu"] = "click to return to the menu",
	["fora do ranking (fase reiniciada ou teste)"] = "not ranked (phase restarted or test)",

	-- muro
	["JOGAR"] = "PLAY",
	["DESAFIO DO DIA"] = "DAILY CHALLENGE",
	["DESAFIO"] = "CHALLENGE",
	["Run completa"] = "Full run",
	["Sem tempos ainda"] = "No times yet",

	-- tela Skins
	["Skin"] = "Outfit",
	["Efeitos"] = "Effects",
	["Apoiador"] = "Supporter",
	["★ Apoiador"] = "★ Supporter",
	["Só aparência: nada muda o tempo."] = "Looks only: nothing changes your time.",
	["Prévia: sai ao fechar a tela."] = "Preview: gone when you close this.",
	["Selo, cor no muro e rastro. Não muda o tempo."] = "Badge, wall color and trail. Does not change your time.",
	["Compras abrem na publicação"] = "Purchases open at release",
	["Sem rastro"] = "No trail",
	["Sem efeito de vitória"] = "No victory effect",
	["Rastro de Brasas"] = "Ember Trail",
	["Rastro de Neve"] = "Snow Trail",
	["Rastro de Folhas"] = "Leaf Trail",
	["Rastro do Veterano"] = "Veteran Trail",
	["Rastro de Faíscas"] = "Spark Trail",
	["Rastro do Desafiante"] = "Challenger Trail",
	["Rastro da Aurora"] = "Aurora Trail",
	["Rastro do Apoiador"] = "Supporter Trail",
	["Vitória: Fogos"] = "Victory: Fireworks",
	["Vitória: Chuva de Moedas"] = "Victory: Coin Rain",
	["Vitória: Chuva de Estrelas"] = "Victory: Star Rain",
	["Vitória: Confete"] = "Victory: Confetti",
	["conclua uma run"] = "finish a run",
	["conclua um desafio"] = "finish a challenge",
	["feche uma fase"] = "clear a phase",
	["3 desafios do dia"] = "3 daily challenges",
	["3 estrelas numa fase"] = "3 stars in a phase",
	["entre no top 10"] = "reach the top 10",
	["vem com o Apoiador"] = "comes with Supporter",
	["Aprendiz"] = "Apprentice",
	["Bruxo do Campo"] = "Field Witch",
	["Arquimago"] = "Archmage",
	["Mago de Batalha"] = "Battle Mage",
	["Feiticeira das Marés"] = "Tide Sorceress",
	["Druida"] = "Druid",
	["Feiticeiro Sombrio"] = "Dark Sorcerer",
	["Caçador de Bruxos"] = "Witch Hunter",
	["Abóbora"] = "Pumpkin",
	["Estrelado"] = "Starry",
	["Aço e Brasa"] = "Steel and Ember",
	["Marés"] = "Tides",
	["Bosque"] = "Grove",
	["Sombrio"] = "Shadow",
	["Prata"] = "Silver",
} :: { [string]: string }

-- frases com um pedaço que muda; %1 e %2 também são traduzidos
local PATTERNS = {
	{ "^(.-)  ✓$", "%1  ✓" },
	{ "^(.-)  ·  (.+)$", "%1  ·  %2" },
	{ "^Desafio: só o (.+)$", "Challenge: %1 only" },
	{ "^Fase (%d+/%d+)$", "Phase %1" },
	{ "^Fase (%d+): (.+)$", "Phase %1: %2" },
	{ "^Fase ([%d:%.]+)$", "Time %1" },
	{ "^recorde ([%d:%.]+)$", "best %1" },
	{ "^bônus (.+)$", "bonus %1" },
	{ "^melhor run (.+)$", "best run %1" },
	{ "^Tempo total (.+)$", "Total time %1" },
	{ "^Comprar (.+)$", "Buy %1" },
	{ "^(.+) %(simulado%)$", "%1 (simulated)" },
	{ "^nível (.+)$", "level %1" },
	{ "^slot (%d+)$", "slot %1" },
	{ "^(.+) no slot (%d+)$", "%1 in slot %2" },
	{ "^Sua posição: (.+)$", "Your position: %1" },
	{ "^Seu melhor neste modo: (.+)$", "Your best in this mode: %1" },
	{ "^(%d+)º(%+?)$", "#%1%2" },
	{ "^Conquista: (.+)$", "Unlocked: %1" },
	{ "^(%d+) dano$", "%1 damage" },
	{ "^([^:]+): (.+)$", "%1: %2" },
}

local function translate(text: string): string
	local found = Lang.EN[text]
	if found then
		return found
	end
	if string.find(text, "\n", 1, true) then
		local lines = string.split(text, "\n")
		for index, line in lines do
			lines[index] = translate(line)
		end
		return table.concat(lines, "\n")
	end
	for _, rule in PATTERNS do
		local first, second = string.match(text, rule[1])
		if first then
			-- quando não há captura, o primeiro valor é o próprio texto
			local parts = { translate(first), if second then translate(second) else "" }
			return (string.gsub(rule[2], "%%([12])", function(number)
				return parts[tonumber(number) :: number]
			end))
		end
	end
	if string.find(text, " · ", 1, true) then
		local parts = string.split(text, " · ")
		for index, part in parts do
			parts[index] = translate(part)
		end
		return table.concat(parts, " · ")
	end
	return text
end

function Lang.translate(text: string, language: string): string
	return if language == "pt" then text else translate(text)
end

function Lang.pick(locale: string): string
	return if string.sub(string.lower(locale), 1, 2) == "pt" then "pt" else "en"
end

return Lang

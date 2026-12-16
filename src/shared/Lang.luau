--!strict
-- Todo texto do jogo, em inglês e português. O código escreve a chave ({menu.play}) e a
-- tela troca pelo texto no idioma do jogador. Sem instâncias, para testar fora do Studio.
local Lang = {}

Lang.Languages = { "en", "pt" }

-- chave = { inglês, português }; %1 e %2 são os pedaços que mudam
Lang.Text = {
	-- menu e botões
	["menu.play"] = { "Play", "Jogar" },
	["menu.challenges"] = { "Challenges", "Desafios" },
	["menu.challengesTitle"] = { "CHALLENGES", "DESAFIOS" },
	["menu.daily"] = { "Daily challenge", "Desafio do dia" },
	["menu.dailyToday"] = { "Daily challenge · %1 · %2", "Desafio do dia · %1 · %2" },
	["menu.practice"] = { "Practice", "Treino" },
	["menu.skins"] = { "Skins", "Skins" },
	["common.back"] = { "Back", "Voltar" },
	["hud.shop"] = { "Shop", "Loja" },
	["hud.shopKey"] = { "Shop (B)", "Loja (B)" },
	["hud.cities"] = { "Cities", "Cidades" },
	["hud.citiesKey"] = { "Cities (C)", "Cidades (C)" },
	["hud.reset"] = { "Reset", "Resetar" },
	["hud.resetKey"] = { "Reset (R)", "Resetar (R)" },
	["hud.restartPhase"] = { "Restart phase", "Reiniciar fase" },
	["hud.soundOn"] = { "Sound: on", "Som: ligado" },
	["hud.soundOff"] = { "Sound: off", "Som: desligado" },
	["hud.motionOn"] = { "Shake and flashes: on", "Tremor e clarões: sim" },
	["hud.motionOff"] = { "Shake and flashes: off", "Tremor e clarões: não" },
	["hud.menu"] = { "Menu", "Menu" },
	["hud.leave"] = { "Really leave?", "Sair mesmo?" },
	["hud.teleport"] = { "Teleport", "Teleporte" },
	["hud.teleportKey"] = { "Teleport (Q)", "Teleporte (Q)" },
	["hud.destination"] = { "Tap the destination", "Toque no destino" },
	["hud.armSlash"] = { "Arm giant slash", "Armar corte gigante" },
	["hud.armedSlash"] = { "Giant slash: tap the target", "Corte gigante: toque no alvo" },
	["hud.help"] = {
		"  1-6  weapons\n  B  shop\n  Q  teleport\n  C  cities\n  R  restart\n  M  sound · T  shake",
		"  1-6  armas\n  B  loja\n  Q  teleporte\n  C  cidades\n  R  reiniciar\n  M  som · T  tremor",
	},
	["hud.busy"] = {
		"Another mage is playing in this server.\nLeave and rejoin to get one of your own.",
		"Outro mago está jogando neste servidor.\nSaia e entre de novo para ter um só seu.",
	},
	["hud.ruin"] = { "%1: %2% / %3%", "%1: %2% / %3%" },
	["hud.ruinPhase"] = { "Phase %1 · %2: %3% / %4%", "Fase %1 · %2: %3% / %4%" },
	["hud.ruinDaily"] = { "Daily challenge · %1: %2% / %3%", "Desafio do dia · %1: %2% / %3%" },
	["hud.attack"] = { "Attack to start", "Atire para começar" },

	-- dicas
	["hint.fire.click"] = { "Click: fireball from your staff", "Clique: bola de fogo do seu cajado" },
	["hint.fire.tap"] = { "Tap: fireball from your staff", "Toque: bola de fogo do seu cajado" },
	["hint.meteor.click"] = { "Click where the meteor will fall", "Clique onde o meteoro vai cair" },
	["hint.meteor.tap"] = { "Tap where the meteor will fall", "Toque onde o meteoro vai cair" },
	["hint.slash.click"] = {
		"Click to slash · hold for the giant one, it releases itself",
		"Clique para cortar · segure para o gigante, que sai sozinho",
	},
	["hint.slash.tap"] = {
		"Tap to slash · keep holding for the giant one, it releases itself",
		"Toque para cortar · segure o dedo para o gigante, que sai sozinho",
	},
	["hint.bolt.click"] = {
		"Click the target: lightning leaves your staff",
		"Clique no alvo: o raio sai do seu cajado",
	},
	["hint.bolt.tap"] = {
		"Tap the target: lightning leaves your staff",
		"Toque no alvo: o raio sai do seu cajado",
	},
	["hint.hurricane.click"] = { "Click to send the tornado that way", "Clique para soltar o furacão nessa direção" },
	["hint.hurricane.tap"] = { "Tap to send the tornado that way", "Toque para soltar o furacão nessa direção" },
	["hint.lance.click"] = { "Click and sweep with the mouse", "Clique e varra com o mouse" },
	["hint.lance.tap"] = { "Tap and sweep with your finger", "Toque e varra com o dedo" },
	["hint.charged"] = { "Charged!", "Carregado!" },
	["hint.charging"] = { "Charging...", "Carregando..." },
	["hint.far"] = { "Out of range", "Fora do alcance" },

	-- armas, atributos, personagem
	["weapon.fire"] = { "Fire Staff", "Cajado do Fogo" },
	["weapon.fire.short"] = { "Fire", "Fogo" },
	["weapon.bolt"] = { "Lightning Staff", "Cajado do Raio" },
	["weapon.bolt.short"] = { "Bolt", "Raio" },
	["weapon.hurricane"] = { "Wind Staff", "Cajado do Vento" },
	["weapon.hurricane.short"] = { "Tornado", "Furacão" },
	["weapon.slash"] = { "Magic Sword", "Espada Mágica" },
	["weapon.slash.short"] = { "Sword", "Espada" },
	["weapon.meteor"] = { "Meteor Staff", "Cajado do Meteoro" },
	["weapon.meteor.short"] = { "Meteor", "Meteoro" },
	["weapon.lance"] = { "Lance of the End", "Lança do Fim" },
	["weapon.lance.short"] = { "Lance", "Lança" },
	["attr.Damage"] = { "Damage", "Dano" },
	["attr.Radius"] = { "Size", "Tamanho" },
	["attr.Range"] = { "Range", "Alcance" },
	["attr.Cooldown"] = { "Cooldown", "Recarga" },
	["attr.Speed"] = { "Speed", "Velocidade" },
	["attr.Jump"] = { "Jump", "Pulo" },
	["attr.Glide"] = { "Glide (fall)", "Planar (queda)" },
	["move.speed"] = { "Running", "Corrida" },
	["move.boots"] = { "Hermes Boots", "Botas de Hermes" },
	["move.teleport"] = { "Teleport", "Teleporte" },

	-- loja
	["shop.title"] = { "SHOP · B closes", "LOJA · B fecha" },
	["shop.weapons"] = { "Weapons", "Armas" },
	["shop.character"] = { "Character", "Personagem" },
	["shop.upgrades"] = { "slot %1 · see upgrades", "slot %1 · ver upgrades" },
	["shop.level"] = { "%1 · level %2/%3", "%1 · nível %2/%3" },
	["shop.levelOf"] = { "%1: %2 · level %3/%4", "%1: %2 · nível %3/%4" },
	["shop.max"] = { "%1 · max", "%1 · máximo" },
	["shop.inSlot"] = { "%1 in slot %2", "%1 no slot %2" },
	["shop.upgraded"] = { "%1 level %2", "%1 nível %2" },
	["error.unknownWeapon"] = { "Unknown weapon", "Arma desconhecida" },
	["error.locked"] = { "The weapon is locked in a challenge", "No desafio a arma é travada" },
	["error.haveWeapon"] = { "You already own this weapon", "Você já tem essa arma" },
	["error.money"] = { "Not enough Marizetes", "Marizetes insuficientes" },
	["error.unknownItem"] = { "Unknown item", "Item desconhecido" },
	["error.haveItem"] = { "You already own this item", "Você já tem esse item" },
	["error.noUpgrade"] = { "Upgrade unavailable", "Upgrade indisponível" },
	["error.unknownUpgrade"] = { "Unknown upgrade", "Upgrade desconhecido" },
	["error.maxLevel"] = { "Max level", "Nível máximo" },
	["error.notSold"] = { "This item is not for sale", "Este item não é vendido" },
	["error.have"] = { "You already own it", "Você já tem" },
	["store.unlocked"] = { "%1 unlocked", "%1 liberado" },

	-- cidades
	["city.vila"] = { "Valley Village", "Vila do Vale" },
	["city.reino"] = { "Valley Kingdom", "Reino do Vale" },
	["city.moderna"] = { "Modern City", "Cidade Moderna" },
	["city.porto"] = { "Snow Harbor", "Porto na Neve" },
	["city.here"] = { "%1 · you are here", "%1 · você está aqui" },
	["city.travel"] = { "%1 · travel", "%1 · viajar" },

	-- mensagens do servidor
	["msg.practice"] = { "Practice: everything unlocked", "Treino: tudo liberado" },
	["msg.start"] = { "Phase 1: start with the Fireball", "Fase 1: comece com a Bola de Fogo" },
	["msg.challenge"] = { "Challenge: %1 only", "Desafio: só o %1" },
	["msg.phase"] = { "Phase %1: %2", "Fase %1: %2" },
	["msg.cleared"] = { "Phase cleared: upgrades kept", "Fase concluída: upgrades mantidos" },
	["msg.clearedKeep"] = {
		"Phase cleared: upgrades and weapons kept",
		"Fase concluída: upgrades e armas mantidos",
	},
	["msg.restarted"] = {
		"Phase restarted: this run leaves the ranking",
		"Fase reiniciada: esta run sai do ranking",
	},
	["msg.runDone"] = { "Run complete", "Run concluída" },
	["msg.welcome"] = {
		"Click a building to destroy it · Menu has challenges and skins",
		"Clique numa construção para destruir · o Menu tem desafios e skins",
	},
	["msg.achievement"] = { "Unlocked: %1", "Conquista: %1" },

	-- resultado
	["result.city"] = { "CITY DESTROYED!", "CIDADE DESTRUÍDA!" },
	["result.run"] = { "RUN COMPLETE!", "RUN CONCLUÍDA!" },
	["result.phase"] = { "PHASE CLEARED!", "FASE CONCLUÍDA!" },
	["result.daily"] = { "DAILY CHALLENGE COMPLETE!", "DESAFIO DO DIA CONCLUÍDO!" },
	["result.times"] = { "Time %1 · best %2 · bonus %3 Marizetes", "Fase %1 · recorde %2 · bônus %3 Marizetes" },
	["result.total"] = { "Total time %1", "Tempo total %1" },
	["result.bestRun"] = { "best run %1", "melhor run %1" },
	["result.unranked"] = {
		"not ranked (phase restarted or test)",
		"fora do ranking (fase reiniciada ou teste)",
	},
	["result.again"] = { "click to play again", "clique para jogar de novo" },
	["result.back"] = { "click to return to the menu", "clique para voltar ao menu" },
	["result.kept"] = { "Upgrades kept", "Upgrades mantidos" },
	["result.keptWeapons"] = { "Upgrades and weapons kept", "Upgrades e armas mantidos" },
	["result.nextTap"] = { "Shop to buy · tap here to continue", "Loja para comprar · toque aqui para seguir" },
	["result.nextClick"] = {
		"B to shop · click here for the next phase",
		"B compra · clique aqui para a próxima fase",
	},
	["num.damage"] = { "%1 damage", "%1 dano" },

	-- muro
	["wall.play"] = { "PLAY", "JOGAR" },
	["wall.daily"] = { "DAILY CHALLENGE · %1", "DESAFIO DO DIA · %1" },
	["wall.challenge"] = { "CHALLENGE · %1", "DESAFIO · %1" },
	["wall.fullRun"] = { "Full run", "Run completa" },
	["wall.empty"] = { "No times yet", "Sem tempos ainda" },
	["wall.place"] = { "#%1", "%1º" },
	["wall.position"] = { "Your position: %1", "Sua posição: %1" },
	["wall.best"] = { "Your best in this mode: %1", "Seu melhor neste modo: %1" },

	-- tela Skins
	["store.tab.skin"] = { "Outfit", "Skin" },
	["store.tab.set"] = { "Weapons", "Armas" },
	["store.tab.effects"] = { "Effects", "Efeitos" },
	["store.tab.supporter"] = { "Supporter", "Apoiador" },
	["store.badge"] = { "★ Supporter", "★ Apoiador" },
	["store.looks"] = { "Looks only: nothing changes your time.", "Só aparência: nada muda o tempo." },
	["store.preview"] = { "Preview: gone when you close this.", "Prévia: sai ao fechar a tela." },
	["store.supporterInfo"] = {
		"Badge, wall color and trail. Does not change your time.",
		"Selo, cor no muro e rastro. Não muda o tempo.",
	},
	["store.closed"] = { "Purchases open at release", "Compras abrem na publicação" },
	["store.buy"] = { "Buy %1 · %2 R$ (simulated)", "Comprar %1 · %2 R$ (simulado)" },

	["trail.nenhum"] = { "No trail", "Sem rastro" },
	["trail.brasas"] = { "Ember Trail", "Rastro de Brasas" },
	["trail.neve"] = { "Snow Trail", "Rastro de Neve" },
	["trail.folhas"] = { "Leaf Trail", "Rastro de Folhas" },
	["trail.veterano"] = { "Veteran Trail", "Rastro do Veterano" },
	["trail.faiscas"] = { "Spark Trail", "Rastro de Faíscas" },
	["trail.desafiante"] = { "Challenger Trail", "Rastro do Desafiante" },
	["trail.aurora"] = { "Aurora Trail", "Rastro da Aurora" },
	["trail.apoiador"] = { "Supporter Trail", "Rastro do Apoiador" },
	["win.nenhum"] = { "No victory effect", "Sem efeito de vitória" },
	["win.fogos"] = { "Victory: Fireworks", "Vitória: Fogos" },
	["win.moedas"] = { "Victory: Coin Rain", "Vitória: Chuva de Moedas" },
	["win.podio"] = { "Victory: Star Rain", "Vitória: Chuva de Estrelas" },
	["win.confete"] = { "Victory: Confetti", "Vitória: Confete" },
	["supporter.apoiador"] = { "Supporter", "Apoiador" },
	["how.run"] = { "finish a run", "conclua uma run" },
	["how.challenge"] = { "finish a challenge", "conclua um desafio" },
	["how.phase"] = { "clear a phase", "feche uma fase" },
	["how.daily"] = { "3 daily challenges", "3 desafios do dia" },
	["how.stars"] = { "3 stars in a phase", "3 estrelas numa fase" },
	["how.top"] = { "reach the top 10", "entre no top 10" },
	["how.supporter"] = { "comes with Supporter", "vem com o Apoiador" },

	["skin.aprendiz"] = { "Apprentice", "Aprendiz" },
	["skin.campo"] = { "Field Witch", "Bruxo do Campo" },
	["skin.arquimago"] = { "Archmage", "Arquimago" },
	["skin.batalha"] = { "Battle Mage", "Mago de Batalha" },
	["skin.mares"] = { "Tide Sorceress", "Feiticeira das Marés" },
	["skin.druida"] = { "Druid", "Druida" },
	["skin.sombrio"] = { "Dark Sorcerer", "Feiticeiro Sombrio" },
	["skin.cacador"] = { "Witch Hunter", "Caçador de Bruxos" },
	["set.aprendiz"] = { "Apprentice", "Aprendiz" },
	["set.campo"] = { "Pumpkin", "Abóbora" },
	["set.arquimago"] = { "Starry", "Estrelado" },
	["set.batalha"] = { "Steel and Ember", "Aço e Brasa" },
	["set.mares"] = { "Tides", "Marés" },
	["set.druida"] = { "Grove", "Bosque" },
	["set.sombrio"] = { "Shadow", "Sombrio" },
	["set.cacador"] = { "Silver", "Prata" },
} :: { [string]: { string } }

-- monta a chave com os pedaços: Lang.key("msg.phase", 2, nome) → "{msg.phase:2|nome}"
function Lang.key(key: string, ...: any): string
	local count = select("#", ...)
	if count == 0 then
		return "{" .. key .. "}"
	end
	local parts = {}
	for index = 1, count do
		parts[index] = tostring((select(index, ...)))
	end
	return "{" .. key .. ":" .. table.concat(parts, "|") .. "}"
end

-- troca as chaves do texto, das de dentro para as de fora
function Lang.translate(text: string, language: string): string
	local column = if language == "pt" then 2 else 1
	local found = 1
	while found > 0 do
		text, found = string.gsub(text, "{([^{}]*)}", function(body: string): string
			local key, rest = string.match(body, "^([^:]*):(.*)$")
			local entry = Lang.Text[key or body]
			if not entry then
				return "?" .. body
			end
			local parts = if rest then string.split(rest, "|") else {}
			return (string.gsub(entry[column], "%%(%d)", function(number: string): string
				return parts[tonumber(number) :: number] or ""
			end))
		end)
	end
	return text
end

-- conta em português começa em português; as outras, em inglês
function Lang.pick(locale: string): string
	return if string.sub(string.lower(locale), 1, 2) == "pt" then "pt" else "en"
end

return Lang

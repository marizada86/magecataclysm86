--!strict
-- Marizetes: o dinheiro de jogo. Só aparência; o saldo continua sendo o atributo "Dinheiro".
-- Não confundir com o R$ da tela Skins, que é Robux.
local Currency = {}

Currency.Name = "Marizetes"
-- rbxassetid:// da moeda (conta marizada86, enviada em 15/12/2026); vazio faz a interface usar o nome.
-- Se aparecer um quadrado vazio, o número é o do Decal e falta o id da Imagem associada.
Currency.Icon = "rbxassetid://139033871006031"

-- agrupa de três em três com espaço fino (neutro entre inglês e português): 12 400
function Currency.format(amount: number): string
	local text = tostring(math.floor(amount))
	local result = text
	repeat
		text = result
		result = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1\u{2009}%2")
	until result == text
	return result
end

-- valor com o nome, para onde não cabe só o ícone
function Currency.label(amount: number): string
	return `{Currency.format(amount)} {Currency.Name}`
end

return Currency

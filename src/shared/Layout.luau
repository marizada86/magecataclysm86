--!strict
-- Quanto a interface encolhe em telas pequenas. Sem serviços do Roblox, para os testes.
local Layout = {}

-- no toque o quadro virtual é menor: botões e texto ficam maiores no dedo
function Layout.scale(width: number, height: number, touch: boolean): number
	local wide, tall = if touch then 900 else 1100, if touch then 520 else 620
	return math.clamp(math.min(width / wide, height / tall), 0.55, 1)
end

-- distância entre os slots de arma: mais juntos no toque, para não bater no botão de pulo
function Layout.slot(touch: boolean): number
	return if touch then 100 else 124
end

return Layout

--!strict
-- Animações por código, sem subir assets: move o ombro do braço que segura a arma.
local RunService = game:GetService("RunService")

-- quadros: tempo (s), braço para cima (graus), para o lado (graus), tronco para trás (graus).
-- A arma aponta para a frente com o braço baixo; acima de 90 ela já vai para trás.
type Keys = { { number } }
type Cast = { motor: Motor6D, waist: Motor6D?, keys: Keys, r15: boolean, born: number, smooth: boolean }

local POSES: { [string]: Keys } = {
	-- ergue o cajado e desce no alvo
	fire = { { 0, 0, 0 }, { 0.12, 135, 0, 10 }, { 0.17, 135, 0, 10 }, { 0.27, 15, 0, -12 }, { 0.42, 15, 0, -12 }, { 0.55, 0, 0 } },
	bolt = { { 0, 0, 0 }, { 0.12, 150, 0 }, { 0.35, 95, 0 }, { 0.6, 95, 0 }, { 0.75, 0, 0 } },
	-- gira o cajado para soltar o vento
	hurricane = { { 0, 0, 0 }, { 0.15, 90, 70 }, { 0.4, 100, -60 }, { 0.65, 90, 60 }, { 0.9, 100, -20 }, { 1.05, 0, 0 } },
	-- segurando o clique: espada puxada para trás, juntando força
	wind = { { 0, 0, 0 }, { 0.28, 195, 25, 20 }, { 600, 195, 25, 20 } },
	-- golpes: leva a espada para trás e solta para a frente
	slash1 = { { 0, 0, 0 }, { 0.11, 180, 45, 14 }, { 0.2, 25, -50, -16 }, { 0.3, 25, -50, -16 }, { 0.42, 0, 0 } },
	slash2 = { { 0, 0, 0 }, { 0.11, 170, -65, 14 }, { 0.2, 35, 45, -16 }, { 0.3, 35, 45, -16 }, { 0.42, 0, 0 } },
	slash3 = { { 0, 0, 0 }, { 0.13, 205, 0, 20 }, { 0.22, 10, 0, -22 }, { 0.34, 10, 0, -22 }, { 0.46, 0, 0 } },
	charged = { { 0, 195, 25, 20 }, { 0.07, 215, 30, 28 }, { 0.17, 5, -35, -28 }, { 0.5, 5, -35, -28 }, { 0.68, 0, 0 } },
	-- aponta o céu de onde o meteoro sai e desce até onde ele cai
	meteor = { { 0, 0, 0 }, { 0.3, 165, 0 }, { 0.7, 165, 0 }, { 1.6, 70, 0 }, { 1.95, 70, 0 }, { 2.15, 0, 0 } },
	-- ergue, finca e segura enquanto o feixe varre
	lance = { { 0, 0, 0 }, { 0.3, 150, 0 }, { 0.75, 150, 0 }, { 0.9, 85, 0 }, { 3.5, 85, 0 }, { 3.7, 0, 0 } },
}

local casting: { [Model]: Cast } = {}

local Anim = {}

local function release(cast: Cast)
	-- o tronco nem sempre é animado: devolve ao normal
	if cast.waist then
		cast.waist.Transform = CFrame.identity
	end
end

function Anim.stop(character: Model)
	local cast = casting[character]
	if cast then
		release(cast)
		casting[character] = nil
	end
end

function Anim.play(character: Model, kind: string)
	local torso = character:FindFirstChild("Torso")
	local upper = character:FindFirstChild("RightUpperArm")
	local motor: Motor6D?
	if upper then
		motor = upper:FindFirstChild("RightShoulder") :: Motor6D?
	else
		motor = torso and torso:FindFirstChild("Right Shoulder") :: Motor6D?
	end
	local waist: Motor6D?
	if upper then
		local upperTorso = character:FindFirstChild("UpperTorso")
		waist = upperTorso and upperTorso:FindFirstChild("Waist") :: Motor6D?
	else
		local root = character:FindFirstChild("HumanoidRootPart")
		waist = root and root:FindFirstChild("RootJoint") :: Motor6D?
	end
	if motor and POSES[kind] then
		-- quem já está em pose continua dela, sem voltar a andar no meio
		casting[character] = {
			motor = motor,
			waist = waist,
			keys = POSES[kind],
			r15 = upper ~= nil,
			born = os.clock(),
			smooth = casting[character] == nil,
		}
	end
end

-- Stepped roda depois do Animator, então a pose vale sobre a animação de andar.
RunService.Stepped:Connect(function()
	local now = os.clock()
	for character, cast in casting do
		local keys, age = cast.keys, now - cast.born
		local last = keys[#keys][1]
		if age >= last or not cast.motor.Parent then
			release(cast)
			casting[character] = nil
			continue
		end
		local index = 2
		while age > keys[index][1] do
			index += 1
		end
		local a, b = keys[index - 1], keys[index]
		local t = (age - a[1]) / (b[1] - a[1])
		local raise = math.rad(a[2] + (b[2] - a[2]) * t)
		local side = math.rad(a[3] + (b[3] - a[3]) * t)
		local pose = CFrame.Angles(0, side, 0)
			* (if cast.r15 then CFrame.Angles(raise, 0, 0) else CFrame.Angles(0, 0, raise))
		-- entra e sai suave da animação de andar
		local entry = if cast.smooth then age / 0.08 else 1
		local weight = math.clamp(math.min(entry, (last - age) / 0.08), 0, 1)
		cast.motor.Transform = cast.motor.Transform:Lerp(pose, weight)
		local waist = cast.waist
		if waist then
			local before, after = a[4] or 0, b[4] or 0
			local lean = math.rad(before + (after - before) * t) * weight
			-- na junta do R6 o eixo é invertido
			waist.Transform = CFrame.Angles(if cast.r15 then lean else -lean, 0, 0)
		end
	end
end)

return Anim

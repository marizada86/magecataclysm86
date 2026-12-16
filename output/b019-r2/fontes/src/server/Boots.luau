--!strict
-- As Botas de Hermes no personagem: peças presas aos pés, com asinhas dos lados.
local Boots = {}

local NAME = "BotasHermes"
local LEATHER = Color3.fromRGB(150, 96, 48)
local GOLD = Color3.fromRGB(240, 190, 70)
local FEATHER = Color3.fromRGB(250, 250, 255)

-- penas de cima para baixo: comprimento, altura no pé e quanto a ponta de trás sobe
local FEATHERS = {
	{ length = 1.5, height = 0.42, lift = 38 },
	{ length = 1.2, height = 0.18, lift = 24 },
	{ length = 0.9, height = -0.04, lift = 10 },
}

local function piece(model: Model, limb: BasePart, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
	local part = Instance.new("Part")
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = limb.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
end

-- side: -1 pé esquerdo, 1 pé direito
local function boot(model: Model, limb: BasePart, side: number)
	-- no R15 o pé é uma peça baixa; no R6 é a perna inteira e a bota fica na ponta
	local short = limb.Size.Y < 1.2
	local height = if short then limb.Size.Y + 0.55 else 0.85
	local center = if short then 0.22 else -limb.Size.Y / 2 + height / 2
	local width, depth = limb.Size.X + 0.16, limb.Size.Z + 0.16
	local base = CFrame.new(0, center, 0)
	piece(model, limb, Vector3.new(width, height, depth), base, LEATHER, Enum.Material.SmoothPlastic)
	piece(model, limb, Vector3.new(width + 0.08, 0.16, depth + 0.08), base * CFrame.new(0, height / 2, 0), GOLD, Enum.Material.Metal)
	for _, feather in FEATHERS do
		local hinge = base
			* CFrame.new(side * (width / 2 + 0.09), feather.height - 0.1, -0.15)
			* CFrame.Angles(0, side * math.rad(16), 0)
			* CFrame.Angles(math.rad(-feather.lift), 0, 0)
		piece(
			model,
			limb,
			Vector3.new(0.12, 0.24, feather.length),
			hinge * CFrame.new(0, 0, feather.length / 2),
			FEATHER,
			Enum.Material.SmoothPlastic
		)
	end
end

function Boots.apply(character: Model, wanted: boolean)
	local current = character:FindFirstChild(NAME)
	if not wanted then
		if current then
			current:Destroy()
		end
		return
	end
	if current then
		return
	end
	local left = (character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg")) :: BasePart?
	local right = (character:FindFirstChild("RightFoot") or character:FindFirstChild("Right Leg")) :: BasePart?
	if not left or not right then
		return
	end
	local model = Instance.new("Model")
	model.Name = NAME
	model.Parent = character
	boot(model, left, -1)
	boot(model, right, 1)
end

return Boots

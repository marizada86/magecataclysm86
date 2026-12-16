--!strict
-- Veste a skin e o conjunto de armas. Tudo são peças sem colisão e sem massa: só aparência.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Skins = require(shared_:WaitForChild("Skins"))
local Symbols = require(shared_:WaitForChild("Symbols"))
local Store = require(shared_:WaitForChild("Store"))

local OUTFIT = "Roupa"

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local METAL, CLOTH, NEON = Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Neon
local PLASTIC, WOOD = Enum.Material.SmoothPlastic, Enum.Material.Wood
local FLAT = CFrame.Angles(0, 0, math.rad(90)) -- o eixo do cilindro é o X

local function part(
	parent: Instance,
	anchor: BasePart,
	size: Vector3,
	offset: CFrame,
	color: { number },
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local piece = Instance.new("Part")
	if shape then
		piece.Shape = shape
	end
	piece.Size = size
	piece.Color = rgb(color)
	piece.Material = material
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.Massless = true
	piece.CFrame = anchor.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = piece
	weld.Parent = piece
	piece.Parent = parent
	return piece
end

-- pincel preso a uma parte do corpo
local function brush(model: Model, anchor: BasePart)
	local b = {}
	function b.box(size: Vector3, offset: CFrame, color: { number }, material: Enum.Material?)
		return part(model, anchor, size, offset, color, material or CLOTH)
	end
	function b.ball(diameter: number, offset: CFrame, color: { number }, material: Enum.Material?)
		return part(model, anchor, Vector3.one * diameter, offset, color, material or PLASTIC, Enum.PartType.Ball)
	end
	-- disco deitado, para abas e chapéus
	function b.disc(diameter: number, height: number, offset: CFrame, color: { number }, material: Enum.Material?)
		return part(model, anchor, Vector3.new(height, diameter, diameter), offset * FLAT, color, material or CLOTH, Enum.PartType.Cylinder)
	end
	function b.cone(y: number, height: number, diameter: number, color: { number })
		local steps = 6
		for step = 1, steps do
			local width = diameter * (1 - (step - 1) / steps)
			b.disc(width, height / steps + 0.02, CFrame.new(0, y + (step - 0.5) * height / steps, 0), color)
		end
	end
	return b
end

local WHITE, DARK, SAND = { 233, 233, 238 }, { 12, 9, 16 }, { 227, 196, 107 }

type Gear = {
	head: any,
	torso: any,
	waist: any,
	drop: number, -- do centro do tronco até a cintura
	skin: Skins.Skin,
}

-- saia de quatro panos, um pouco abertos, do cinto para baixo
local function skirt(gear: Gear, length: number)
	local w, color, trim = gear.waist, gear.skin.robe, gear.skin.trim
	for _, side in { 1, -1 } do
		local face = CFrame.new(0, -0.15, side * 0.52) * CFrame.Angles(math.rad(-side * 9), 0, 0) * CFrame.new(0, -length / 2, side * 0.06)
		w.box(Vector3.new(2.1, length, 0.1), face, color)
		w.box(Vector3.new(2.15, 0.14, 0.13), face * CFrame.new(0, -length / 2, 0), trim)
		local flank = CFrame.new(side * 1.05, -0.15, 0) * CFrame.Angles(0, 0, math.rad(side * 7)) * CFrame.new(side * 0.04, -length / 2, 0)
		w.box(Vector3.new(0.1, length, 1.05), flank, color)
	end
end

local function cape(gear: Gear, color: { number }, trim: { number })
	local hang = CFrame.new(0, 0.7, 0.6) * CFrame.Angles(math.rad(-10), 0, 0)
	gear.torso.box(Vector3.new(2.1, 2.9, 0.12), hang * CFrame.new(0, -1.45, 0.08), color)
	gear.torso.box(Vector3.new(2.14, 0.18, 0.15), hang * CFrame.new(0, -2.9, 0.08), trim)
end

local OUTFITS: { [string]: (Gear) -> () } = {
	aprendiz = function(g)
		g.head.disc(2, 0.14, CFrame.new(0, 0.55, 0), g.skin.trim)
		g.head.cone(0.6, 1.1, 1.35, g.skin.robe)
		skirt(g, 1.3)
	end,
	campo = function(g)
		g.head.disc(3.4, 0.16, CFrame.new(0, 0.55, 0), { 201, 164, 74 })
		g.head.cone(0.62, 1.5, 1.45, SAND)
		g.head.disc(1.45, 0.24, CFrame.new(0, 0.74, 0), { 192, 83, 46 })
		-- corvo no ombro direito
		g.torso.ball(0.6, CFrame.new(1.2, 1.25, 0), { 23, 21, 28 })
		g.torso.ball(0.38, CFrame.new(1.2, 1.65, -0.18), { 23, 21, 28 })
		g.torso.box(Vector3.new(0.12, 0.12, 0.34), CFrame.new(1.2, 1.62, -0.48), { 224, 160, 48 }, PLASTIC)
		-- abóbora nas costas, presa por uma alça
		g.torso.ball(1.1, CFrame.new(0, -0.1, 0.9), g.skin.glow)
		g.torso.box(Vector3.new(0.18, 0.4, 0.18), CFrame.new(0, 0.58, 0.9), { 76, 122, 42 }, WOOD)
		g.torso.box(Vector3.new(0.2, 2.2, 0.08), CFrame.new(0, 0, 0.54) * CFrame.Angles(0, 0, math.rad(38)), g.skin.legs)
	end,
	arquimago = function(g)
		g.head.disc(2.3, 0.16, CFrame.new(0, 0.55, 0), g.skin.trim)
		g.head.cone(0.62, 2.4, 1.5, g.skin.robe)
		g.head.ball(0.34, CFrame.new(0, 1.3, -0.62), g.skin.trim, NEON)
		-- barba
		g.head.box(Vector3.new(0.9, 0.7, 0.2), CFrame.new(0, -0.55, -0.62), WHITE)
		g.head.box(Vector3.new(0.55, 0.6, 0.18), CFrame.new(0, -1.1, -0.66), WHITE)
		skirt(g, 2.1)
		cape(g, { 31, 52, 120 }, g.skin.trim)
		for _, spot in { { 0, -0.2, 0.62 }, { -0.6, -1.2, 0.34 }, { 0.6, -0.9, 0.38 } } do
			local center = CFrame.new(0, 0.7, 0.6) * CFrame.Angles(math.rad(-10), 0, 0) * CFrame.new(spot[1], -1.45 + spot[2], 0.17)
			local size = if spot[1] == 0 then 0.7 else 0.3
			for turn = 0, 1 do
				g.torso.box(Vector3.new(size, size, 0.05), center * CFrame.Angles(0, 0, math.rad(45 * turn)), g.skin.trim, NEON)
			end
		end
	end,
	batalha = function(g)
		g.head.box(Vector3.new(1.42, 0.55, 1.42), CFrame.new(0, 0.5, 0), g.skin.robe, METAL)
		g.head.box(Vector3.new(1.42, 0.9, 0.2), CFrame.new(0, -0.1, 0.66), g.skin.robe, METAL)
		g.head.box(Vector3.new(0.24, 0.75, 1.3), CFrame.new(0, 1.1, 0.05), g.skin.trim)
		for _, side in { 1, -1 } do
			g.torso.box(Vector3.new(1.3, 0.55, 1.35), CFrame.new(side * 1.45, 0.85, 0) * CFrame.Angles(0, 0, math.rad(-side * 14)), { 139, 148, 162 }, METAL)
		end
		g.torso.box(Vector3.new(2.12, 1.5, 0.14), CFrame.new(0, 0, -0.55), g.skin.robe, METAL)
		g.torso.box(Vector3.new(0.22, 0.95, 0.06), CFrame.new(0, 0, -0.65), g.skin.glow, NEON)
		g.torso.box(Vector3.new(0.7, 0.2, 0.06), CFrame.new(0, 0.1, -0.65), g.skin.glow, NEON)
		cape(g, g.skin.trim, { 110, 31, 24 })
		g.torso.box(Vector3.new(0.6, 0.6, 0.05), CFrame.new(0, 0.7, 0.6) * CFrame.Angles(math.rad(-10), 0, 0) * CFrame.new(0, -1.3, 0.17) * CFrame.Angles(0, 0, math.rad(45)), g.skin.glow, NEON)
	end,
	mares = function(g)
		local hair, coral = { 43, 95, 138 }, { 255, 127, 110 }
		g.head.box(Vector3.new(1.36, 0.4, 1.36), CFrame.new(0, 0.55, 0), hair)
		g.head.box(Vector3.new(1.36, 2, 0.3), CFrame.new(0, -0.3, 0.62), hair)
		g.head.disc(1.45, 0.18, CFrame.new(0, 0.82, 0), coral, PLASTIC)
		for index = 0, 6 do
			local angle = index / 7 * math.pi * 2
			local tall = if index % 2 == 0 then 1 else 0.6
			g.head.box(Vector3.new(0.18, tall, 0.18), CFrame.new(math.cos(angle) * 0.6, 0.9 + tall / 2, math.sin(angle) * 0.6), coral, PLASTIC)
		end
		g.torso.ball(0.4, CFrame.new(0, 0.45, -0.55), { 244, 239, 226 })
		skirt(g, 2)
		cape(g, { 99, 201, 207 }, g.skin.trim)
		g.torso.box(Vector3.new(2.14, 0.14, 0.16), CFrame.new(0, 0.7, 0.6) * CFrame.Angles(math.rad(-10), 0, 0) * CFrame.new(0, -2.1, 0.1), g.skin.trim, NEON)
	end,
	druida = function(g)
		local antler, leaf = { 165, 122, 72 }, { 143, 191, 90 }
		g.head.disc(1.45, 0.3, CFrame.new(0, 0.55, 0), { 63, 106, 42 })
		for _, side in { 1, -1 } do
			local stem = CFrame.new(side * 0.55, 0.65, 0) * CFrame.Angles(0, 0, math.rad(-side * 48))
			g.head.box(Vector3.new(0.22, 1.7, 0.22), stem * CFrame.new(0, 0.85, 0), antler, WOOD)
			g.head.box(Vector3.new(0.16, 0.75, 0.16), stem * CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(side * 55)) * CFrame.new(0, 0.37, 0), antler, WOOD)
			g.head.box(Vector3.new(0.14, 0.55, 0.14), stem * CFrame.new(0, 1.65, 0) * CFrame.Angles(0, 0, math.rad(side * 50)) * CFrame.new(0, 0.27, 0), antler, WOOD)
			g.torso.ball(0.75, CFrame.new(side * 0.9, 0.85, 0), leaf, CLOTH)
		end
		skirt(g, 1.8)
		cape(g, { 63, 106, 42 }, { 46, 80, 32 })
		local hang = CFrame.new(0, 0.7, 0.6) * CFrame.Angles(math.rad(-10), 0, 0)
		for row = 0, 3 do
			for column = -1, 1 do
				local at = CFrame.new(column * 0.65 + (row % 2) * 0.2 - 0.1, -0.45 - row * 0.65, 0.17)
				g.torso.box(Vector3.new(0.3, 0.45, 0.06), hang * at * CFrame.Angles(0, 0, math.rad(45)), if (row + column) % 2 == 0 then leaf else g.skin.spark)
			end
		end
	end,
	cacador = function(g)
		local leather, silver = g.skin.robe, { 190, 198, 208 }
		-- chapéu de aba larga e copa baixa, com fivela
		g.head.disc(3, 0.14, CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(6), 0, 0), leather)
		g.head.disc(1.4, 0.75, CFrame.new(0, 0.98, 0), leather)
		g.head.disc(1.46, 0.2, CFrame.new(0, 0.72, 0), g.skin.trim)
		g.head.box(Vector3.new(0.28, 0.2, 0.08), CFrame.new(0, 0.72, -0.73), silver, METAL)
		-- lenço cobrindo o queixo e gola alta
		g.head.box(Vector3.new(1.34, 0.5, 1.34), CFrame.new(0, -0.45, 0), g.skin.trim)
		for _, side in { 1, -1 } do
			g.torso.box(Vector3.new(0.14, 0.9, 1), CFrame.new(side * 0.85, 1.05, 0.05) * CFrame.Angles(0, 0, math.rad(-side * 16)), leather)
		end
		skirt(g, 1.9)
		-- bandoleira com frascos e lanterna no cinto
		g.torso.box(Vector3.new(0.24, 2.3, 0.08), CFrame.new(0, 0, -0.55) * CFrame.Angles(0, 0, math.rad(-40)), g.skin.boots)
		for index = -1, 1 do
			local at = CFrame.new(index * 0.4, index * 0.48, -0.66)
			g.torso.box(Vector3.new(0.2, 0.34, 0.14), at, if index == 0 then g.skin.spark else { 110, 200, 170 }, NEON)
		end
		g.waist.box(Vector3.new(0.34, 0.5, 0.34), CFrame.new(1.2, -0.4, 0), g.skin.spark, NEON)
		g.waist.box(Vector3.new(0.42, 0.1, 0.42), CFrame.new(1.2, -0.12, 0), silver, METAL)
		g.waist.box(Vector3.new(0.42, 0.1, 0.42), CFrame.new(1.2, -0.68, 0), silver, METAL)
		cape(g, g.skin.legs, g.skin.trim)
	end,
	sombrio = function(g)
		local robe = g.skin.robe
		-- capuz: topo, fundo e lados; o rosto vira sombra com dois olhos
		g.head.box(Vector3.new(1.55, 0.25, 1.55), CFrame.new(0, 0.72, 0), robe)
		g.head.box(Vector3.new(1.55, 1.55, 0.22), CFrame.new(0, 0, 0.72), robe)
		for _, side in { 1, -1 } do
			g.head.box(Vector3.new(0.2, 1.55, 1.5), CFrame.new(side * 0.72, 0, 0), robe)
			g.head.box(Vector3.new(0.22, 0.14, 0.08), CFrame.new(side * 0.26, 0.08, -0.7), g.skin.trim, NEON)
		end
		g.head.cone(0.8, 1, 1.2, robe)
		g.head.box(Vector3.new(1.22, 1.15, 0.12), CFrame.new(0, -0.02, -0.62), DARK, PLASTIC)
		g.torso.box(Vector3.new(0.2, 1.1, 0.06), CFrame.new(0, 0, -0.54), g.skin.trim, NEON)
		skirt(g, 2.1)
		cape(g, { 34, 27, 43 }, g.skin.trim)
		local hang = CFrame.new(0, 0.7, 0.6) * CFrame.Angles(math.rad(-10), 0, 0) * CFrame.new(0, -1.3, 0.17)
		for turn = 0, 3 do
			g.torso.box(Vector3.new(0.09, 1.1, 0.05), hang * CFrame.Angles(0, 0, math.rad(45 * turn)), g.skin.trim, NEON)
		end
	end,
}

local BODY: { [string]: string } = {
	UpperTorso = "robe", LowerTorso = "robe", Torso = "robe",
	LeftUpperArm = "robe", LeftLowerArm = "robe", RightUpperArm = "robe", RightLowerArm = "robe",
	["Left Arm"] = "robe", ["Right Arm"] = "robe",
	LeftUpperLeg = "legs", LeftLowerLeg = "legs", RightUpperLeg = "legs", RightLowerLeg = "legs",
	["Left Leg"] = "legs", ["Right Leg"] = "legs",
	LeftFoot = "boots", RightFoot = "boots",
}

-- roupa e acessórios do avatar saem de cena: senão atravessam a skin
local function strip(item: Instance)
	if item:IsA("Accessory") then
		for _, inner in item:GetDescendants() do
			if inner:IsA("BasePart") or inner:IsA("Decal") then
				(inner :: any).Transparency = 1
			end
		end
	elseif item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") or item:IsA("CharacterMesh") then
		task.defer(item.Destroy, item)
	end
end

local watched: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local Wardrobe = {}

local dress: (Model, Skins.Skin) -> ()

-- as cores do avatar chegam depois e voltam por cima: pinta a cada chamada,
-- inclusive o BodyColors, que é quem as reaplica
local function paint(character: Model, skin: Skins.Skin)
	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local body = character:FindFirstChildOfClass("BodyColors")
	local hands = if body then body.HeadColor3 else head.Color
	if body then
		body.TorsoColor3 = rgb(skin.robe)
		body.LeftArmColor3, body.RightArmColor3 = rgb(skin.robe), rgb(skin.robe)
		body.LeftLegColor3, body.RightLegColor3 = rgb(skin.legs), rgb(skin.legs)
	end
	for _, item in character:GetChildren() do
		if not item:IsA("BasePart") then
			continue
		end
		local role = BODY[item.Name]
		if role then
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
			local surface = item:FindFirstChildOfClass("SurfaceAppearance")
			if surface then
				surface:Destroy()
			end
			item.Color = rgb((skin :: any)[role])
		elseif string.find(item.Name, "Hand") then
			item.Color = hands
		end
	end
end

function dress(character: Model, skin: Skins.Skin)
	for _, item in character:GetChildren() do
		strip(item)
	end
	paint(character, skin)
	local current = character:FindFirstChild(OUTFIT)
	if current and current:GetAttribute("Skin") == skin.id then
		return
	end
	local head = character:FindFirstChild("Head") :: BasePart?
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	if not head or not torso then
		return
	end
	if current then
		current:Destroy()
	end
	if not watched[character] then
		watched[character] = true
		character.ChildAdded:Connect(strip)
		-- se a aparência ainda não chegou, pinta de novo quando chegar
		local player = Players:GetPlayerFromCharacter(character)
		if player then
			player.CharacterAppearanceLoaded:Connect(function(loaded)
				if loaded == character then
					dress(character, Skins.get(player:GetAttribute("Skin")))
				end
			end)
		end
	end
	local model = Instance.new("Model")
	model.Name = OUTFIT
	model:SetAttribute("Skin", skin.id)
	model.Parent = character
	local waist = character:FindFirstChild("LowerTorso") :: BasePart?
	local gear: Gear = {
		head = brush(model, head),
		torso = brush(model, torso),
		waist = brush(model, waist or torso),
		drop = 0,
		skin = skin,
	}
	-- no R6 a cintura é a parte de baixo do próprio tronco
	if not waist then
		local low = gear.waist
		local box = low.box
		low.box = function(size, offset, color, material)
			return box(size, CFrame.new(0, -0.8, 0) * offset, color, material)
		end
	end
	-- cinto
	gear.waist.box(Vector3.new(2.08, 0.28, 1.08), CFrame.new(0, 0, 0), skin.trim)
	OUTFITS[skin.id](gear)
end

-- veste o que o jogador escolheu (atributos Skin e Conjunto)
function Wardrobe.apply(player: Player)
	local character = player.Character
	if character then
		dress(character, Skins.get(player:GetAttribute("Skin")))
	end
end

local TRIM_PARTS = { Garra = true, Guarda = true, Coroa = true }

-- enfeite na ponta, no eixo +Y da arma; y é a altura da ponta
local ORNAMENTS: { [string]: (any, number, Skins.Skin) -> () } = {
	campo = function(b, y, skin)
		b.ball(1.25, CFrame.new(0, y, 0), skin.glow)
		b.box(Vector3.new(0.2, 0.45, 0.2), CFrame.new(0, y + 0.75, 0), { 76, 122, 42 }, WOOD)
	end,
	arquimago = function(b, y, skin)
		for turn = 0, 1 do
			b.box(Vector3.new(0.62, 0.62, 0.14), CFrame.new(0, y + 1.1, 0) * CFrame.Angles(0, 0, math.rad(45 * turn)), skin.spark, NEON)
		end
	end,
	batalha = function(b, y, skin)
		b.disc(1.15, 0.45, CFrame.new(0, y - 0.45, 0), { 47, 51, 59 }, METAL)
		for _, side in { 1, -1 } do
			b.box(Vector3.new(0.14, 0.9, 0.14), CFrame.new(side * 0.55, y + 0.1, 0) * CFrame.Angles(0, 0, math.rad(side * 18)), skin.spark, METAL)
		end
	end,
	mares = function(b, y, skin)
		for _, side in { 1, -1 } do
			b.ball(0.8, CFrame.new(side * 0.55, y - 0.1, 0), { 244, 239, 226 })
		end
		b.ball(0.4, CFrame.new(0, y + 0.85, 0), skin.spark, NEON)
	end,
	druida = function(b, y, skin)
		for _, side in { 1, -1 } do
			b.box(Vector3.new(0.22, 1.1, 0.22), CFrame.new(side * 0.55, y - 0.1, 0) * CFrame.Angles(0, 0, math.rad(side * 28)), skin.shaft, WOOD)
			b.box(Vector3.new(0.34, 0.5, 0.08), CFrame.new(side * 0.95, y + 0.45, 0) * CFrame.Angles(0, 0, math.rad(45)), skin.spark, PLASTIC)
		end
	end,
	cacador = function(b, y, skin)
		-- lâmina em cruz e uma lanterna pendurada
		b.box(Vector3.new(1.3, 0.18, 0.18), CFrame.new(0, y - 0.45, 0), skin.shaft, METAL)
		b.box(Vector3.new(0.18, 1, 0.18), CFrame.new(0, y + 0.8, 0), skin.glow, METAL)
		b.box(Vector3.new(0.3, 0.42, 0.3), CFrame.new(0.62, y - 0.8, 0), skin.spark, NEON)
	end,
	sombrio = function(b, y, skin)
		b.box(Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, y + 1.15, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), skin.glow, NEON)
		for _, side in { 1, -1 } do
			b.box(Vector3.new(0.14, 1, 0.14), CFrame.new(side * 0.5, y - 0.1, 0) * CFrame.Angles(0, 0, math.rad(side * 20)), skin.shaft, METAL)
		end
	end,
}

-- pinta a arma já soldada na mão; "spell" decide a cor do anel dos cajados
function Wardrobe.weapon(player: Player, weapon: Model, spell: string)
	local skin = Skins.get(player:GetAttribute("Conjunto"))
	if skin.id == Skins.Default then
		return
	end
	for _, item in weapon:GetChildren() do
		if not item:IsA("BasePart") then
			continue
		end
		if item.Name == "Punho" then
			item.Color = rgb(skin.grip)
		elseif item.Name == "Haste" then
			item.Color = rgb(skin.shaft)
		elseif TRIM_PARTS[item.Name] then
			item.Color = rgb(skin.shaft)
		elseif item.Name == "Ponta" or item.Name == "Lamina" then
			item.Color = rgb(skin.glow)
		elseif item.Name == "Fio" then
			item.Color = rgb(skin.spark)
		end
	end
	local punho = weapon:FindFirstChild("Punho") :: BasePart?
	local tip = weapon:FindFirstChild("Ponta") :: BasePart?
	if not punho or not tip then
		-- espada: o enfeite vai no cabo
		if punho then
			brush(weapon, punho).ball(0.6, CFrame.new(0, -0.75, 0), skin.spark, NEON)
		end
		return
	end
	local b = brush(weapon, punho)
	local y = punho.CFrame:PointToObjectSpace(tip.Position).Y
	ORNAMENTS[skin.id](b, y, skin)
	if spell ~= "lance" then
		-- o anel guarda a cor da magia, para saber qual cajado está na mão
		b.disc(0.85, 0.18, CFrame.new(0, y - 1.15, 0), Symbols.List[spell].color, NEON)
	end
end

-- salvo só no jogo publicado
local store: DataStore? = nil
if not RunService:IsStudio() then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("MC86_visual_1")
	end)
	store = if ok then result else nil
end

type Look = { [string]: string }
local owned: { [Player]: { [string]: boolean } } = {}
local chosen: { [Player]: Look } = {}

local function save(player: Player)
	local data, look, mine = store, chosen[player], owned[player]
	if data and look and mine then
		local value: any = table.clone(look)
		value.owned = Store.encode(mine)
		local ok, err = pcall(function()
			data:SetAsync(tostring(player.UserId), value)
		end)
		if not ok then
			warn(`[cataclismo] visual não salvo: {err}`)
		end
	end
end

local function publish(player: Player)
	local mine = owned[player] or {}
	player:SetAttribute("Posse", Store.encode(mine))
	player:SetAttribute("Apoiador", Store.owns(mine, "trail", "apoiador"))
end

local function show(player: Player, slot: string, id: string)
	player:SetAttribute((Store.Attribute :: any)[slot], id)
	if slot == "skin" then
		Wardrobe.apply(player)
	end
end

-- veste o que é seu; o que não é fica só de prévia, até fechar a tela
function Wardrobe.choose(player: Player, slot: unknown, id: unknown): boolean
	local item = Store.find(slot, id)
	local mine, look = owned[player], chosen[player]
	if not item or item.slot == "supporter" or not mine or not look then
		return false
	end
	show(player, item.slot, item.id)
	if Store.owns(mine, item.slot, item.id) then
		look[item.slot] = item.id
		task.spawn(save, player)
	end
	return true
end

-- desfaz a prévia
function Wardrobe.revert(player: Player)
	local look = chosen[player]
	if look then
		for slot, id in look do
			show(player, slot, id)
		end
	end
end

-- no Studio a compra é simulada; publicado, espera os passes (B-017)
function Wardrobe.buy(player: Player, slot: unknown, id: unknown): boolean
	local mine = owned[player]
	if not mine or not RunService:IsStudio() then
		return false
	end
	local bought, message = Store.buy(mine, slot, id)
	if bought then
		print(`[cataclismo] compra simulada: {message}`)
		publish(player)
		Wardrobe.choose(player, slot, id)
	end
	return bought
end

-- prêmio de quem joga; devolve true só na primeira vez
function Wardrobe.grant(player: Player, slot: string, id: string): boolean
	local mine = owned[player]
	local item = Store.find(slot, id)
	if not mine or not item or item.kind ~= "earned" or Store.owns(mine, slot, id) then
		return false
	end
	mine[Store.key(slot, id)] = true
	publish(player)
	task.spawn(save, player)
	return true
end

local function load(player: Player)
	owned[player] = {}
	chosen[player] = table.clone(Store.Default)
	Wardrobe.revert(player)
	publish(player)
	local data = store
	if not data then
		return
	end
	local ok, saved = pcall(function()
		return data:GetAsync(tostring(player.UserId))
	end)
	if ok and type(saved) == "table" and chosen[player] then
		owned[player] = Store.decode(saved.owned)
		for slot in Store.Default do
			local id = saved[slot]
			if Store.owns(owned[player], slot, id) then
				chosen[player][slot] = id
			end
		end
		publish(player)
		Wardrobe.revert(player)
	end
end

function Wardrobe.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player], chosen[player] = nil, nil
	end)
end

return Wardrobe

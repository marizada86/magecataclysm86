--!strict
-- Espetáculo local: aviso, meteoro, impacto, destroços e tremor de câmera.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Config"))
local WeaponStats = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("WeaponStats"))

local FIRE, DARK = Color3.fromRGB(255, 132, 36), Color3.fromRGB(34, 26, 24)
local Skins = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Skins"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local limit = if UserInputService.TouchEnabled then Config.Debris.LimitTouch else Config.Debris.LimitDesktop

local folder = Instance.new("Folder")
folder.Name = "CataFx"
folder.Parent = workspace

local pieces: { BasePart } = {}
local shake = 0
local generation = 0

local Fx = { reducedMotion = false }

-- o conjunto de armas do jogador; nil no padrão, que mantém as cores originais
function Fx.style(): Skins.Skin?
	local skin = Skins.get(Players.LocalPlayer:GetAttribute("Conjunto"))
	return if skin.id == Skins.Default then nil else skin
end

function Fx.tint(original: Color3, second: boolean?): Color3
	local style = Fx.style()
	if not style then
		return original
	end
	local color = if second then style.spark else style.glow
	return Color3.fromRGB(color[1], color[2], color[3])
end
local lastCollapse = 0

-- peça de efeito: neon, sem colisão nem consulta

function Fx.ghost(name: string, shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = folder
	return part
end

local function fade(part: BasePart, seconds: number, size: Vector3)
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = size, Transparency = 1 }):Play()
	Debris:AddItem(part, seconds + 0.1)
end

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- ponta da arma do conjurador, ou a mão
function Fx.tip(caster: Player): BasePart?
	local character = caster.Character
	if not character then
		return nil
	end
	local weapon = character:FindFirstChild("Arma")
	return (
		weapon and weapon:FindFirstChild("Ponta")
		or weapon and weapon:FindFirstChild("Lamina")
		or character:FindFirstChild("RightHand")
		or character:FindFirstChild("Right Arm")
	) :: BasePart?
end

function Fx.warn(target: Vector3, caster: Player, radius: number)
	local M = Config.Meteor
	local crater = radius * 0.55
	local mine = generation
	local ring = Fx.ghost(
		"Aviso",
		Enum.PartType.Cylinder,
		Vector3.new(0.4, 4, 4),
		CFrame.new(target + Vector3.new(0, 0.6, 0)) * UPRIGHT,
		Fx.tint(FIRE)
	)
	ring.Transparency = 0.55
	TweenService:Create(ring, TweenInfo.new(M.Warning), { Size = Vector3.new(0.4, crater * 2, crater * 2) }):Play()
	Debris:AddItem(ring, M.Warning)

	local from = target + Vector3.new(M.SkyOffset.x, M.SkyOffset.y, M.SkyOffset.z)
	-- o cajado abre o portal no céu: o meteoro sai dali
	local portal = Fx.ghost("Portal", Enum.PartType.Ball, Vector3.one * 2, CFrame.new(from), Fx.tint(FIRE))
	portal.Transparency = 0.45
	TweenService:Create(portal, TweenInfo.new(0.5), { Size = Vector3.one * radius * 0.8 }):Play()
	Debris:AddItem(portal, M.Warning * 0.7)
	local tip = Fx.tip(caster)
	if tip then
		local length = (from - tip.Position).Magnitude
		local ray = Fx.ghost("Invocacao", Enum.PartType.Block, Vector3.new(0.5, 0.5, length), CFrame.lookAt((from + tip.Position) / 2, from), Fx.tint(FIRE))
		fade(ray, 0.6, Vector3.new(0.05, 0.05, length))
	end
	local rock = Fx.ghost("Meteoro", Enum.PartType.Ball, Vector3.one * radius * 0.45, CFrame.new(from), DARK)
	rock.Material = Enum.Material.CrackedLava
	local fire = Instance.new("Fire")
	fire.Size = radius * 0.6
	fire.Heat = 0
	fire.Color = Fx.tint(FIRE)
	fire.Parent = rock
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position, bottom.Position = Vector3.new(0, radius * 0.18, 0), Vector3.new(0, -radius * 0.18, 0)
	top.Parent, bottom.Parent = rock, rock
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color = ColorSequence.new(Fx.tint(FIRE), DARK)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.LightEmission = 0.7
	trail.Lifetime = 0.5
	trail.Parent = rock
	local elapsed = 0
	local move, hush = Sound.loop("wind", from, 2, 0.55)
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		local alpha = math.min(elapsed / M.Warning, 1)
		rock.CFrame = CFrame.new(from:Lerp(target, alpha * alpha))
		move(rock.Position)
		if alpha >= 1 or mine ~= generation then
			connection:Disconnect()
			hush()
			rock:Destroy()
		end
	end)
end

local function debris(part: BasePart, velocity: Vector3, charred: boolean)
	local clone = part:Clone()
	clone:ClearAllChildren()
	clone.Transparency = (part:GetAttribute("Transparency0") :: number?) or 0
	clone.Anchored = false
	clone.CanCollide = true
	clone.CanQuery = false
	clone.CanTouch = false
	clone.CastShadow = false
	clone.CollisionGroup = "Destrocos"
	if charred then
		clone.Color = clone.Color:Lerp(DARK, 0.65)
	end
	clone.Parent = folder
	clone.AssemblyLinearVelocity = velocity
	clone.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
	if charred and math.random() < 0.12 then
		local fire = Instance.new("Fire")
		fire.Size = 5
		fire.Parent = clone
	end
	table.insert(pieces, clone)
	while #pieces > limit do
		(table.remove(pieces, 1) :: BasePart):Destroy()
	end
	Debris:AddItem(clone, Config.Debris.Lifetime + math.random() * 2)
end

local function smoke(target: Vector3, radius: number)
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		local offset = if index <= 3 then Vector3.new(0, 2, 0) else Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.6
		local anchor = Fx.ghost("Fumaca", Enum.PartType.Block, Vector3.one, CFrame.new(target + offset + Vector3.new(0, -6, 0)), DARK)
		anchor.Transparency = 1
		local column = Instance.new("Smoke")
		column.Size = 18
		column.RiseVelocity = 14
		column.Opacity = 0.35
		column.Color = Color3.fromRGB(70, 62, 58)
		column.Parent = anchor
		local fire = Instance.new("Fire")
		fire.Size = 10
		fire.Parent = anchor
		task.delay(7, function()
			column.Enabled = false
			fire.Enabled = false
		end)
		Debris:AddItem(anchor, 14)
	end
end

-- o enfeite de cada conjunto espalhado no impacto: forma, material e tamanho
local BITS: { [string]: { shape: Enum.PartType, size: Vector3, material: Enum.Material } } = {
	campo = { shape = Enum.PartType.Ball, size = Vector3.one * 1.3, material = Enum.Material.SmoothPlastic },
	arquimago = { shape = Enum.PartType.Block, size = Vector3.new(0.9, 0.9, 0.2), material = Enum.Material.Neon },
	batalha = { shape = Enum.PartType.Block, size = Vector3.new(0.35, 1.8, 0.35), material = Enum.Material.Metal },
	mares = { shape = Enum.PartType.Ball, size = Vector3.one * 0.9, material = Enum.Material.Glass },
	druida = { shape = Enum.PartType.Block, size = Vector3.new(1.3, 0.12, 0.8), material = Enum.Material.SmoothPlastic },
	sombrio = { shape = Enum.PartType.Block, size = Vector3.new(0.6, 0.6, 0.6), material = Enum.Material.Neon },
	cacador = { shape = Enum.PartType.Block, size = Vector3.new(0.25, 0.25, 1.6), material = Enum.Material.Metal },
}

function Fx.flourish(position: Vector3, radius: number)
	local style = Fx.style()
	if not style or Fx.reducedMotion then
		return
	end
	local bit = BITS[style.id]
	local reach = math.clamp(radius, 6, 30)
	for index = 1, 16 do
		local angle = index / 16 * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local piece = Fx.ghost("Enfeite", bit.shape, bit.size, CFrame.new(position + out * 2), Fx.tint(FIRE, index % 2 == 0))
		piece.Material = bit.material
		local goal = position + out * reach * (0.5 + math.random() * 0.5) + Vector3.new(0, math.random(2, 12), 0)
		TweenService:Create(piece, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(goal) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
			Transparency = 1,
		}):Play()
		Debris:AddItem(piece, 0.75)
	end
end

-- o furacão arrasta os destroços que estão por perto
function Fx.carry(center: Vector3, radius: number)
	for _, piece in pieces do
		local offset = Vector3.new(piece.Position.X - center.X, 0, piece.Position.Z - center.Z)
		if piece.Parent and offset.Magnitude < radius and piece.Position.Y - center.Y < 55 then
			local out = if offset.Magnitude > 0.1 then offset.Unit else Vector3.new(1, 0, 0)
			piece.AssemblyLinearVelocity = Vector3.new(-out.Z, 0, out.X) * 60 - out * 18 + Vector3.new(0, 22, 0)
		end
	end
end

local function scatter(breaks: { any })
	-- muita coisa caindo de uma vez soa como desabamento
	local first = breaks[1]
	if #breaks > 25 and first and first.part and os.clock() - lastCollapse > 0.5 then
		lastCollapse = os.clock()
		Sound.play("boom", first.part.Position, 0.8, 0.38)
	end
	for _, item in breaks do
		if item.part then
			debris(item.part, item.velocity, item.charred)
		end
	end
end

local function rumble(position: Vector3, strength: number, tint: Color3)
	if Fx.reducedMotion then
		return
	end
	local distance = (workspace.CurrentCamera.CFrame.Position - position).Magnitude
	shake = math.max(shake, strength * math.clamp(1.3 - distance / 300, 0.3, 1))
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Brightness = strength * 0.06
	flash.TintColor = tint
	flash.Parent = Lighting
	TweenService:Create(flash, TweenInfo.new(0.35), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	Debris:AddItem(flash, 0.4)
end

local CYAN, PINK = Color3.fromRGB(80, 240, 255), Color3.fromRGB(255, 90, 220)
local VOLT = Color3.fromRGB(190, 220, 255)

-- barra de neon de um ponto a outro, que some afinando
local function beam(a: Vector3, b: Vector3, thickness: number, color: Color3, seconds: number)
	local length = (b - a).Magnitude
	if length < 0.1 then
		return
	end
	local part = Fx.ghost("Traco", Enum.PartType.Block, Vector3.new(thickness, thickness, length), CFrame.lookAt((a + b) / 2, b), color)
	fade(part, seconds, Vector3.new(0.05, 0.05, length))
end

function Fx.slash(a: Vector3, b: Vector3, charged: boolean, breaks: { any }, width: number)
	scatter(breaks)
	local length = (b - a).Magnitude
	local direction = (b - a).Unit
	-- marca brilhante no fundo da fenda
	local sunk = Vector3.new(0, if charged then -12 else -6, 0)
	beam(a + sunk, b + sunk, width * 0.25, Fx.tint(CYAN), if charged then 3 else 1.5)
	-- lâmina de energia que percorre o corte
	local height = 4 + width * (if charged then 2.4 else 2.6)
	local up = Vector3.new(0, height / 2, 0)
	local blade = Fx.ghost(
		"Lamina",
		Enum.PartType.Block,
		Vector3.new(width * 0.22, height, 2 + width * 0.5),
		CFrame.lookAt(a, a + direction) + up,
		if charged then Fx.tint(PINK, true) else Fx.tint(CYAN)
	)
	blade.Transparency = 0.25
	local travel = length / 420
	TweenService:Create(blade, TweenInfo.new(travel, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(b, b + direction) + up }):Play()
	Debris:AddItem(blade, travel + 0.05)
	Fx.flourish(a:Lerp(b, 0.5), width * 2)
	Sound.play("swing", a, 1.5, if charged then 0.7 else 1.7)
	if charged then
		Sound.play("boom", a, 0.6, 1.5)
	end
	rumble(a, math.min((if charged then 1.8 else 0.7) * width / 8, 2), Color3.fromRGB(200, 250, 255))
end

-- esfera de energia que cresce na mão do conjurador
function Fx.charge(caster: Player, seconds: number, size: number, color: Color3)
	local hand = Fx.tip(caster)
	if not hand then
		return
	end
	Sound.play("click", hand.Position, 2, 0.55)
	local orb = Fx.ghost("Carga", Enum.PartType.Ball, Vector3.one * 0.5, hand.CFrame, color)
	orb.Transparency = 0.2
	TweenService:Create(orb, TweenInfo.new(seconds), { Size = Vector3.one * size }):Play()
	local connection = RunService.RenderStepped:Connect(function()
		orb.CFrame = hand.CFrame
	end)
	task.delay(seconds, function()
		connection:Disconnect()
		orb:Destroy()
	end)
end

local function lightning(from: Vector3, to: Vector3, thickness: number)
	local previous = from
	local jitter = math.clamp(math.floor((to - from).Magnitude * 0.08), 1, 6)
	for index = 1, 7 do
		local point = from:Lerp(to, index / 7)
		if index < 7 then
			point += Vector3.new(math.random(-jitter, jitter), math.random(-jitter, jitter) / 2, math.random(-jitter, jitter))
		end
		beam(previous, point, thickness, Fx.tint(VOLT), 0.35)
		previous = point
	end
end

-- quanto o Tamanho já cresceu, de 0 (nível 1) a 1 (nível 5)
function Fx.growth(id: string, radius: number): number
	local sizes = (WeaponStats :: any)[id].Radius
	return math.clamp((radius - sizes[1]) / (sizes[#sizes] - sizes[1]), 0, 1)
end

function Fx.bolt(points: { Vector3 }, cracks: { { Vector3 } }, breaks: { any }, radius: number)
	scatter(breaks)
	local origin, target = points[1], points[2]
	-- no nível 1 é uma faísca fina; no 5, um raio grosso e duplo
	local power = Fx.growth("bolt", radius)
	local thick = 0.3 + power * 2.1
	lightning(origin, target, thick)
	if power > 0.2 then
		lightning(origin, target, thick * 0.4)
	end
	for index = 3, #points do
		task.delay((index - 2) * 0.08, lightning, points[index - 1], points[index], thick * 0.8)
	end
	local sunk = Vector3.new(0, -3, 0)
	for _, line in cracks do
		for index = 1, #line - 1 do
			beam(line[index] + sunk, line[index + 1] + sunk, thick * 0.5, Fx.tint(VOLT), 1.2)
		end
	end
	local anchor = Fx.ghost("Chamas", Enum.PartType.Block, Vector3.one, CFrame.new(target + sunk), DARK)
	anchor.Transparency = 1
	local fire = Instance.new("Fire")
	fire.Size = 3 + power * 14
	fire.Parent = anchor
	Debris:AddItem(anchor, 2 + power * 4)
	Fx.flourish(target, radius)
	Sound.play("boom", target, 0.7 + power, 2.2 - power * 1.1)
	rumble(target, 0.25 + power * 1.55, Color3.fromRGB(215, 230, 255))
end

Fx.scatter = scatter
Fx.rumble = rumble

function Fx.impact(target: Vector3, breaks: { any }, blast: number)
	local radius = blast * 0.55
	scatter(breaks)
	Fx.flourish(target, blast * 0.6)
	Sound.play("boom", target, 2.5, 0.55)
	Sound.play("boom", target, 1.5, 0.95)
	local ball = Fx.ghost("Clarao", Enum.PartType.Ball, Vector3.one * 12, CFrame.new(target), Fx.tint(Color3.fromRGB(255, 226, 150), true))
	fade(ball, 0.6, Vector3.one * radius * 2.6)
	local wave = Fx.ghost("Onda", Enum.PartType.Cylinder, Vector3.new(3, 10, 10), CFrame.new(target + Vector3.new(0, 2, 0)) * UPRIGHT, Fx.tint(FIRE))
	wave.Transparency = 0.35
	fade(wave, 0.9, Vector3.new(1, blast * 3, blast * 3))
	smoke(target, radius)

	local camera = workspace.CurrentCamera
	local distance = (camera.CFrame.Position - target).Magnitude
	if not Fx.reducedMotion then
		shake = math.max(shake, math.clamp(2.6 - distance / 160, 0.5, 2.2))
		local flash = Instance.new("ColorCorrectionEffect")
		flash.Brightness = 0.2
		flash.TintColor = Color3.fromRGB(255, 225, 190)
		flash.Parent = Lighting
		TweenService:Create(flash, TweenInfo.new(0.5), { Brightness = 0, TintColor = Color3.new(1, 1, 1) }):Play()
		Debris:AddItem(flash, 0.6)
	end
end

-- bola de fogo saindo da ponta da arma
function Fx.fireball(origin: Vector3, impact: Vector3, travel: number, radius: number)
	local mine = generation
	Sound.play("swing", origin, 1, 0.6)
	local ball = Fx.ghost("BolaDeFogo", Enum.PartType.Ball, Vector3.one * radius * 0.3, CFrame.new(origin), Fx.tint(FIRE))
	local fire = Instance.new("Fire")
	fire.Size = radius * 0.6
	fire.Heat = 0
	fire.Color = Fx.tint(Color3.fromRGB(236, 139, 70))
	fire.SecondaryColor = Fx.tint(Color3.fromRGB(139, 80, 55), true)
	fire.Parent = ball
	local elapsed = 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		ball.CFrame = CFrame.new(origin:Lerp(impact, math.min(elapsed / math.max(travel, 0.01), 1)))
		if elapsed >= travel or mine ~= generation then
			connection:Disconnect()
			ball:Destroy()
		end
	end)
end

function Fx.burst(impact: Vector3, radius: number, breaks: { any })
	scatter(breaks)
	Fx.flourish(impact, radius)
	Sound.play("boom", impact, 0.5 + radius / 25, math.clamp(1.8 - radius / 18, 0.75, 1.35))
	local core = Fx.ghost("Explosao", Enum.PartType.Ball, Vector3.one * 2, CFrame.new(impact), Fx.tint(Color3.fromRGB(255, 220, 130), true))
	fade(core, 0.3, Vector3.one * radius * 1.6)
	local glow = Fx.ghost("Brasa", Enum.PartType.Ball, Vector3.one * 2, CFrame.new(impact), Fx.tint(FIRE))
	glow.Transparency = 0.5
	fade(glow, 0.45, Vector3.one * radius * 2)
	rumble(impact, 0.35, Color3.fromRGB(255, 220, 190))
end

-- clarões na saída e na chegada do teleporte
function Fx.blink(from: Vector3, to: Vector3)
	for _, spot in { from, to } do
		local flash = Fx.ghost("Salto", Enum.PartType.Ball, Vector3.one * 2, CFrame.new(spot), Color3.fromRGB(120, 210, 255))
		fade(flash, 0.35, Vector3.one * 12)
	end
end

-- sopro que empurra para cima: anéis sob os pés e riscos de ar subindo
function Fx.windJump(root: BasePart)
	local white = Color3.fromRGB(220, 242, 255)
	for wave = 0, 3 do
		task.delay(wave * 0.11, function()
			if not root.Parent then
				return
			end
			local feet = root.Position - Vector3.new(0, 3, 0)
			local ring = Fx.ghost("Vento", Enum.PartType.Cylinder, Vector3.new(0.2, 3, 3), CFrame.new(feet) * UPRIGHT, white)
			ring.Transparency = 0.45
			fade(ring, 0.45, Vector3.new(0.2, 13 - wave * 2, 13 - wave * 2))
			if Fx.reducedMotion then
				return
			end
			for index = 1, 6 do
				local angle = math.rad(index * 60 + wave * 25)
				local from = feet + Vector3.new(math.cos(angle) * 2.6, -1, math.sin(angle) * 2.6)
				local streak = Fx.ghost("Vento", Enum.PartType.Block, Vector3.new(0.18, 3.5, 0.18), CFrame.new(from), white)
				streak.Transparency = 0.25
				TweenService:Create(streak, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(from + Vector3.new(0, 9, 0)),
					Size = Vector3.new(0.05, 6, 0.05),
					Transparency = 1,
				}):Play()
				Debris:AddItem(streak, 0.5)
			end
		end)
	end
end

function Fx.reset()
	generation += 1
	shake = 0
	folder:ClearAllChildren()
	table.clear(pieces)
end

RunService.RenderStepped:Connect(function(dt)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if shake > 0.02 then
		humanoid.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * shake * 2
		shake *= math.exp(-4 * dt)
	else
		humanoid.CameraOffset = Vector3.zero
		shake = 0
	end
end)

return Fx

--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Config"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Storm = require(script.Parent:WaitForChild("Storm"))
local Anim = require(script.Parent:WaitForChild("Anim"))
local Sound = require(script.Parent:WaitForChild("Sound"))
require(script.Parent:WaitForChild("WallUi"))
local Skins = require(game:GetService("ReplicatedStorage"):WaitForChild("CataShared"):WaitForChild("Skins"))
local Cosmetics = require(script.Parent:WaitForChild("Cosmetics"))
local Layout = require(game:GetService("ReplicatedStorage"):WaitForChild("CataShared"):WaitForChild("Layout"))
local Numbers = require(script.Parent:WaitForChild("Numbers"))
local Sigil = require(script.Parent:WaitForChild("Sigil"))
local Cooldown = require(script.Parent:WaitForChild("Cooldown"))
local Localize = require(script.Parent:WaitForChild("Localize"))
local ShopUi = require(script.Parent:WaitForChild("ShopUi"))
local Movement = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Movement"))
local CityUi = require(script.Parent:WaitForChild("CityUi"))
local MenuUi = require(script.Parent:WaitForChild("MenuUi"))
local Run = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Run"))
local Cities = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Cities"))
local Shop = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Shop"))
local WeaponStats = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("WeaponStats"))

local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent
local event = ReplicatedStorage:WaitForChild("CataEvent") :: RemoteEvent
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "CataHud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
-- cobre o HUD, o muro e o selo de apoiador
Localize.watch(player:WaitForChild("PlayerGui"))
local function localizeCharacter(other: Player)
	other.CharacterAdded:Connect(Localize.watch)
	if other.Character then
		Localize.watch(other.Character)
	end
end
Players.PlayerAdded:Connect(localizeCharacter)
for _, other in Players:GetPlayers() do
	localizeCharacter(other)
end

-- em telas pequenas tudo encolhe junto; o quadro cresce na mesma proporção para cobrir a tela
local hud = Instance.new("Frame")
hud.Name = "Quadro"
hud.BackgroundTransparency = 1
hud.Parent = gui
local scaler = Instance.new("UIScale")
scaler.Parent = hud
local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	local scale = Layout.scale(view.X, view.Y, UserInputService.TouchEnabled)
	scaler.Scale = scale
	hud.Size = UDim2.fromScale(1 / scale, 1 / scale)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
local touch = UserInputService.TouchEnabled

-- um toque em botão também chega como toque no mundo; marca para não virar golpe
local buttonTouched = 0
local function guard(item: Instance)
	if item:IsA("GuiButton") then
		item.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				buttonTouched = os.clock()
			end
		end)
	end
end
gui.DescendantAdded:Connect(guard)

local function text(className: string, position: UDim2, size: UDim2, anchor: Vector2): any
	local item = Instance.new(className) :: any
	item.Position = position
	item.Size = size
	item.AnchorPoint = anchor
	item.BackgroundColor3 = Color3.fromRGB(22, 18, 22)
	item.BackgroundTransparency = 0.25
	item.BorderSizePixel = 0
	item.TextColor3 = Color3.fromRGB(246, 236, 220)
	item.Font = Enum.Font.GothamBold
	item.TextSize = 18
	local corner = Instance.new("UICorner")
	corner.Parent = item
	item.Parent = hud
	return item
end

local hint = text("TextLabel", UDim2.new(0.5, 0, 1, -96), UDim2.fromOffset(440, 32), Vector2.new(0.5, 1))
hint.TextSize = 14

local SPELLS = {
	{ id = "fire", name = "Fogo", hint = "Clique: bola de fogo do seu cajado" },
	{ id = "meteor", name = "Meteoro", hint = "Clique onde o meteoro vai cair" },
	{ id = "slash", name = "Espada", hint = "Clique para cortar · segure para o gigante, que sai sozinho" },
	{ id = "bolt", name = "Raio", hint = "Clique no alvo: o raio sai do seu cajado" },
	{ id = "hurricane", name = "Furacão", hint = "Clique para soltar o furacão nessa direção" },
	{ id = "lance", name = "Lança", hint = "Clique e varra com o mouse" },
}
local byId = {}
for _, spell in SPELLS do
	byId[spell.id] = spell
end
-- os slots seguem a ordem de compra das armas
SPELLS = { byId.fire }
local buttons: { any } = {}
local profile = Shop.newProfile()
local function stat(id: string, attribute: string): number
	return (WeaponStats :: any)[id][attribute][Shop.level(profile, id, attribute)]
end
local ruin = text("TextLabel", UDim2.new(0.5, 0, 0, 16), UDim2.fromOffset(330, 36), Vector2.new(0.5, 0))
local resetButton = text("TextButton", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(150, 40), Vector2.new(1, 0))
local motionButton = text("TextButton", UDim2.new(1, -16, 0, 62), UDim2.fromOffset(150, 34), Vector2.new(1, 0))
local perf = text("TextLabel", UDim2.fromOffset(16, 60), UDim2.fromOffset(200, 32), Vector2.zero)
perf.Visible = false
local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0)
track.Position = UDim2.new(0.5, 0, 0, 96)
track.Size = UDim2.fromOffset(220, 8)
track.BackgroundColor3 = Color3.fromRGB(22, 18, 22)
track.BorderSizePixel = 0
track.Parent = hud
local fill = Instance.new("Frame")
fill.BorderSizePixel = 0
fill.BackgroundColor3 = Color3.fromRGB(255, 140, 50)
fill.Size = UDim2.fromScale(0, 1)
local rounded = Instance.new("UICorner")
rounded.Parent = fill
fill.Parent = track
local soundButton = text("TextButton", UDim2.new(1, -16, 0, 194), UDim2.fromOffset(150, 34), Vector2.new(1, 0))
soundButton.TextSize = 14
local chargeButton = text("TextButton", UDim2.new(0.5, 0, 1, -136), UDim2.fromOffset(220, 40), Vector2.new(0.5, 1))
chargeButton.Visible = false
local charging = false -- no toque: o próximo corte é o gigante
perf.TextSize = 14
resetButton.Text = if touch then "Resetar" else "Resetar (R)"
motionButton.TextSize = 12

local percent = 0
local selected = 1
local readyAt: { [string]: number } = {}
local reload: { [string]: number } = {} -- recarga inteira do último golpe, para a barra
local pressedAt: number? = nil -- botão segurado com a espada
local holding = false -- botão segurado: repete o ataque
local released = false -- o gigante já saiu nesta segurada
type Finger = { input: InputObject, start: Vector3, at: number, moved: boolean }
local finger: Finger? = nil
local combo, lastSlash = 0, 0
local lanceUntil, lastAim = 0, 0
local function currentCity(): Cities.City
	return Cities.find(workspace:GetAttribute("City")) or Cities.List[1]
end
local function mode(): string
	return (workspace:GetAttribute("Mode") :: string?) or "menu"
end
local function racing(): boolean
	return mode() == "run" or mode() == "desafio" or mode() == "diario"
end
local function refresh()
	local phase = workspace:GetAttribute("Phase") :: number?
	local phases = (workspace:GetAttribute("Phases") :: number?) or #Run.Phases
	local prefix = if mode() == "diario" then "Desafio do dia · " elseif racing() and phase then `Fase {phase}/{phases} · ` else ""
	local locked = Shop.find(workspace:GetAttribute("Challenge"))
	if (mode() == "desafio" or mode() == "diario") and locked then
		prefix = `{locked.short} · {prefix}`
	end
	ruin.Text = `{prefix}{currentCity().name}: {percent}% / {Config.Round.Goal}%`
	resetButton.Text = if racing() then "Reiniciar fase" elseif touch then "Resetar" else "Resetar (R)"
	fill.Size = UDim2.fromScale(math.clamp(percent / Config.Round.Goal, 0, 1), 1)
	soundButton.Text = if Sound.muted then "Som: desligado" else "Som: ligado"
	motionButton.Text = if Fx.reducedMotion then "Tremor e clarões: não" else "Tremor e clarões: sim"
end
refresh()
for _, name in { "City", "Mode", "Phase", "Challenge" } do
	workspace:GetAttributeChangedSignal(name):Connect(refresh)
end

local marker = Instance.new("Part")
marker.Name = "Mira"
marker.Shape = Enum.PartType.Cylinder
marker.Size = Vector3.new(0.2, Config.Meteor.CraterRadius * 2, Config.Meteor.CraterRadius * 2)
marker.Color = Color3.fromRGB(255, 180, 80)
marker.Material = Enum.Material.Neon
marker.Transparency = 0.85
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.CastShadow = false

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

-- devolve o ponto mirado e a direção da face atingida
local function aim(screen: Vector2): (Vector3?, Vector3?)
	local camera = workspace.CurrentCamera
	local ignore: { Instance } = { marker }
	local fx = workspace:FindFirstChild("CataFx")
	if fx then
		table.insert(ignore, fx)
	end
	if player.Character then
		table.insert(ignore, player.Character)
	end
	params.FilterDescendantsInstances = ignore
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if not hit then
		return nil
	end
	local p = hit.Position
	local half = currentCity().half
	if math.abs(p.X) > half or math.abs(p.Z) > half then
		return nil
	end
	return Vector3.new(p.X, math.clamp(p.Y, Config.Map.MinY, Config.Map.MaxY), p.Z), hit.Normal
end

local function rootPart(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function animate(caster: Player, kind: string)
	local character = caster.Character
	if character then
		Anim.play(character, kind)
	end
end
local function stopWind()
	if player.Character then
		Anim.stop(player.Character)
	end
end
-- o golpe sai quando o braço vem para a frente
local RELEASE: { [string]: number } = { fire = 0.22, slash = 0.14, charged = 0.09 }

local function cast(screen: Vector2, charged: boolean)
	local target = aim(screen)
	if not target then
		stopWind()
		return
	end
	if mode() == "menu" or workspace:GetAttribute("PhaseDone") then
		stopWind()
		return
	end
	local id = SPELLS[selected].id
	local key, cooldown = id, stat(id, "Cooldown")
	if id == "slash" and charged then
		key, cooldown = "charged", cooldown * Config.Slash.ChargedFactor
	end
	local now = os.clock()
	if now < (readyAt[key] or 0) then
		stopWind()
		return
	end
	-- uma folga para o servidor não recusar o golpe repetido
	readyAt[key] = now + cooldown + 0.04
	reload[key] = cooldown
	if id == "slash" then
		combo = if now - lastSlash < Config.Slash.ComboWindow then combo % 3 + 1 else 1
		lastSlash = now
		-- o combo abre os três cortes em leque
		local root = rootPart()
		if root and not charged then
			local turn = ({ 0, 18, -18 })[combo]
			local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
			local turned = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(flat)
			local half = currentCity().half
			target = Vector3.new(
				math.clamp(root.Position.X + turned.X, -half, half),
				target.Y,
				math.clamp(root.Position.Z + turned.Z, -half, half)
			)
		end
	end
	-- vira o personagem para o alvo, para a arma apontar certo
	local body = rootPart()
	if body then
		local look = Vector3.new(target.X, body.Position.Y, target.Z)
		if (look - body.Position).Magnitude > 1 then
			body.CFrame = CFrame.lookAt(body.Position, look)
		end
	end
	if id == "fire" or id == "slash" then
		-- o próprio gesto começa já no clique; o servidor é avisado na hora do golpe
		animate(player, if id == "fire" then "fire" elseif charged then "charged" else `slash{combo}`)
		local aimed = target
		task.delay(RELEASE[key], function()
			action:FireServer(id, aimed, charged)
		end)
	else
		action:FireServer(id, target, charged)
	end
	if id == "lance" then
		lanceUntil = now + Config.Lance.Channel + Config.Lance.Duration
	end
end

local function choose(index: number)
	if not SPELLS[index] then
		return
	end
	selected = index
	pressedAt, holding, finger = nil, false, nil
	stopWind()
	action:FireServer("select", SPELLS[index].id)
end
local function slots()
	for _, button in buttons do
		button:Destroy()
	end
	table.clear(buttons)
	local chosen = SPELLS[selected].id
	table.clear(SPELLS)
	for _, id in profile.weapons do
		table.insert(SPELLS, byId[id])
	end
	selected = 1
	for index, spell in SPELLS do
		if spell.id == chosen then
			selected = index
		end
		local step = Layout.slot(touch)
		local x = (index - (#SPELLS + 1) / 2) * step
		buttons[index] = text("TextButton", UDim2.new(0.5, x, 1, -24), UDim2.fromOffset(step - 6, 64), Vector2.new(0.5, 1))
		Cooldown.build(buttons[index], Sigil.color(spell.id), UDim2.new(0.5, 0, 1, -10), spell.id == "slash")
		local icon = Sigil.icon(buttons[index], spell.id, UDim2.new(0.5, 0, 0, 19), 24) :: Frame
		icon.ZIndex = 3
		for _, line in icon:GetChildren() do
			(line :: GuiObject).ZIndex = 3
		end
		buttons[index].Activated:Connect(function()
			choose(index)
		end)
	end
end
slots()

ShopUi.create(hud)
CityUi.create(hud)
MenuUi.create(hud)
Cosmetics.start()

-- o tom dos sons acompanha o conjunto de armas
local function retune()
	Sound.pitch = Skins.get(player:GetAttribute("Conjunto")).pitch
end
player:GetAttributeChangedSignal("Conjunto"):Connect(retune)
retune()
-- sair pede dois toques, para não perder a run sem querer
local menuButton = text("TextButton", UDim2.new(1, -16, 0, 234), UDim2.fromOffset(150, 34), Vector2.new(1, 0))
menuButton.TextSize = 14
local leaveAsked = 0
menuButton.Activated:Connect(function()
	if os.clock() - leaveAsked < 3 then
		action:FireServer("menu")
		leaveAsked = 0
	else
		leaveAsked = os.clock()
	end
end)
local cityButton = text("TextButton", UDim2.new(1, -16, 0, 148), UDim2.fromOffset(150, 40), Vector2.new(1, 0))
cityButton.Text = if touch then "Cidades" else "Cidades (C)"
local function toggleCities()
	if mode() ~= "treino" then
		return
	end
	if ShopUi.isOpen() or CityUi.isOpen() then
		ShopUi.toggle()
	end
	CityUi.toggle()
end
local function toggleShop()
	if mode() == "menu" then
		return
	end
	if CityUi.isOpen() then
		CityUi.toggle()
	end
	ShopUi.toggle()
end
cityButton.Activated:Connect(toggleCities)
local shopButton = text("TextButton", UDim2.new(1, -16, 0, 102), UDim2.fromOffset(150, 40), Vector2.new(1, 0))
shopButton.Text = if touch then "Loja" else "Loja (B)"
shopButton.Activated:Connect(function()
	toggleShop()
end)
local wallet = text("TextLabel", UDim2.fromOffset(16, 100), UDim2.fromOffset(150, 36), Vector2.zero)
local function showMoney()
	local money = (player:GetAttribute("Dinheiro") :: number?) or 0
	wallet.Text = `$ {money}`
	profile.money = money
	ShopUi.setMoney(money)
end
player:GetAttributeChangedSignal("Dinheiro"):Connect(showMoney)
showMoney()
player.CharacterAdded:Connect(function()
	task.wait(1)
	action:FireServer("select", SPELLS[selected].id)
end)

-- se o personagem já existia quando o script começou, a arma vai para a mão
if player.Character then
	task.delay(1.5, function()
		action:FireServer("select", SPELLS[selected].id)
	end)
end

local languageButton = text("TextButton", UDim2.new(1, -16, 0, 314), UDim2.fromOffset(150, 34), Vector2.new(1, 0))
languageButton.TextSize = 14
local function showLanguage()
	languageButton.Text = if Localize.language == "pt" then "Idioma: PT" else "Language: EN"
end
languageButton.Activated:Connect(function()
	Localize.toggle()
	showLanguage()
end)
showLanguage()

-- teleporte: no teclado vai para onde o mouse aponta; no toque, arma e toca no chão
local blinkButton = text("TextButton", UDim2.new(1, -16, 0, 274), UDim2.fromOffset(150, 34), Vector2.new(1, 0))
blinkButton.TextSize = 14
local blinking = false
local blinkReady = 0
local blinkReload = 1
Cooldown.build(blinkButton, Color3.fromRGB(80, 180, 255), UDim2.fromScale(0.5, 0.5))

local function blink(screen: Vector2)
	blinking = false
	if not Shop.hasItem(profile, "teleport") or mode() == "menu" or os.clock() < blinkReady then
		return
	end
	local target = aim(screen)
	if not target then
		return
	end
	blinkReload = Movement.Stats.teleport.Cooldown[Shop.level(profile, "teleport", "Cooldown")]
	blinkReady = os.clock() + blinkReload
	action:FireServer("blink", target)
end
blinkButton.Activated:Connect(function()
	blinking = not blinking
end)

-- planar: segurando o pulo no ar, a queda fica limitada
local wasJumping = false
RunService.Heartbeat:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = rootPart()
	if not humanoid or not root or not Shop.hasItem(profile, "boots") then
		return
	end
	local state = humanoid:GetState()
	local jumping = state == Enum.HumanoidStateType.Jumping
	if jumping and not wasJumping then
		Fx.windJump(root)
		Sound.play("swing", root.Position, 2, 0.6)
	end
	wasJumping = jumping
	local held = humanoid.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space)
	if held and state == Enum.HumanoidStateType.Freefall then
		local fall = Movement.Stats.boots.Glide[Shop.level(profile, "boots", "Glide")]
		local velocity = root.AssemblyLinearVelocity
		if velocity.Y < -fall then
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, -fall, velocity.Z)
		end
	end
end)

local function toggleMotion()
	Fx.reducedMotion = not Fx.reducedMotion
	refresh()
end

resetButton.Activated:Connect(function()
	action:FireServer("reset")
end)
motionButton.Activated:Connect(toggleMotion)
local function toggleSound()
	Sound.toggle()
	refresh()
end
soundButton.Activated:Connect(toggleSound)
chargeButton.Activated:Connect(function()
	charging = not charging
end)

-- enquanto o feixe está ligado, arrastar o dedo na tela varre
local touchAim: Vector2? = nil
UserInputService.TouchMoved:Connect(function(input, processed)
	if not processed and os.clock() < lanceUntil then
		local inset = GuiService:GetGuiInset()
		touchAim = Vector2.new(input.Position.X, input.Position.Y) + inset
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if ShopUi.isOpen() or CityUi.isOpen() then
			return
		end
		holding, released = true, false
		if SPELLS[selected].id == "slash" then
			pressedAt = os.clock()
			animate(player, "wind")
		else
			cast(UserInputService:GetMouseLocation(), false)
		end
	elseif input.KeyCode == Enum.KeyCode.One then
		choose(1)
	elseif input.KeyCode == Enum.KeyCode.Two then
		choose(2)
	elseif input.KeyCode == Enum.KeyCode.Three then
		choose(3)
	elseif input.KeyCode == Enum.KeyCode.Four then
		choose(4)
	elseif input.KeyCode == Enum.KeyCode.Five then
		choose(5)
	elseif input.KeyCode == Enum.KeyCode.Six then
		choose(6)
	elseif input.KeyCode == Enum.KeyCode.Q then
		if not ShopUi.isOpen() and not CityUi.isOpen() then
			blink(UserInputService:GetMouseLocation())
		end
	elseif input.KeyCode == Enum.KeyCode.B then
		toggleShop()
	elseif input.KeyCode == Enum.KeyCode.C then
		toggleCities()
	elseif input.KeyCode == Enum.KeyCode.R then
		action:FireServer("reset")
	elseif input.KeyCode == Enum.KeyCode.T then
		toggleMotion()
	elseif input.KeyCode == Enum.KeyCode.M then
		toggleSound()
	elseif input.KeyCode == Enum.KeyCode.P then
		perf.Visible = not perf.Visible
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if finger and input == finger.input then
		-- um toque longo já atacou: não conta como toque de novo
		if holding then
			buttonTouched = os.clock()
		end
		finger, holding, pressedAt = nil, false, nil
		stopWind()
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = false
		if pressedAt then
			local held = os.clock() - pressedAt
			pressedAt = nil
			-- clique curto é corte rápido; depois do gigante, soltar não corta de novo
			if held < Config.Slash.HoldToCharge and not released then
				cast(UserInputService:GetMouseLocation(), false)
			else
				stopWind()
			end
		end
	end
end)
-- no toque, manter o dedo parado começa a repetir; arrastar antes disso só gira a câmera
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.UserInputType ~= Enum.UserInputType.Touch or os.clock() - buttonTouched < 0.1 then
		return
	end
	if not ShopUi.isOpen() and not CityUi.isOpen() then
		finger = { input = input, start = input.Position, at = os.clock(), moved = false }
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if finger and input == finger.input and not holding and (input.Position - finger.start).Magnitude > 24 then
		finger.moved = true
	end
end)

-- repete o ataque enquanto o botão ou o dedo estiver segurado
RunService.RenderStepped:Connect(function()
	local touching = finger
	if touching and not holding and not touching.moved and os.clock() - touching.at >= 0.3 then
		holding, released = true, false
		if SPELLS[selected].id == "slash" then
			pressedAt = os.clock()
			animate(player, "wind")
		end
	end
	if not holding then
		return
	end
	if ShopUi.isOpen() or CityUi.isOpen() or (not touching and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
		holding, pressedAt = false, nil
		stopWind()
		return
	end
	local screen = if touching
		then Vector2.new(touching.input.Position.X, touching.input.Position.Y) + (GuiService:GetGuiInset())
		else UserInputService:GetMouseLocation()
	local now = os.clock()
	local id = SPELLS[selected].id
	if id == "slash" then
		if not pressedAt then
			pressedAt = now
			animate(player, "wind")
		elseif now - pressedAt >= Config.Slash.HoldToCharge and now >= (readyAt.charged or 0) then
			cast(screen, true)
			released = true
			pressedAt = nil
			-- espera o golpe sair antes de puxar a espada de novo
			task.delay(0.7, function()
				if holding and not pressedAt and SPELLS[selected].id == "slash" then
					pressedAt = os.clock()
					animate(player, "wind")
				end
			end)
		end
	elseif now >= (readyAt[id] or 0) then
		touchAim = if touching then screen else touchAim
		cast(screen, false)
	end
end)

-- toque rápido lança; arrastar continua girando a câmera
UserInputService.TouchTapInWorld:Connect(function(position, processed)
	if processed or ShopUi.isOpen() or CityUi.isOpen() or os.clock() - buttonTouched < 0.6 then
		return
	end
	if blinking then
		blink(position)
		return
	end
	local strong = charging and SPELLS[selected].id == "slash"
	charging = false
	touchAim = position
	cast(position, strong)
end)

local busy = text("TextLabel", UDim2.fromScale(0.5, 0.4), UDim2.fromOffset(440, 90), Vector2.new(0.5, 0.5))
busy.Text = "Outro mago está jogando neste servidor.\nSaia e entre de novo para ter um só seu."
busy.Visible = false
local toast = text("TextLabel", UDim2.new(0.5, 0, 0, 150), UDim2.fromOffset(500, 46), Vector2.new(0.5, 0))
toast.TextSize = 15
toast.TextWrapped = true
toast.Visible = false
local toastUntil = 0
local frames, since = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	if now - since >= 1 then
		perf.Text = `{math.round(frames / (now - since))} FPS · {math.round(Stats:GetTotalMemoryUsageMb())} MB`
		frames, since = 0, now
	end
	for index, item in SPELLS do
		buttons[index].BackgroundColor3 = if index == selected then Color3.fromRGB(120, 66, 40) else Color3.fromRGB(22, 18, 22)
		-- a escolhida sobe, para se ver mesmo escura na recarga
		local where = buttons[index].Position
		buttons[index].Position = UDim2.new(where.X.Scale, where.X.Offset, 1, if index == selected then -32 else -24)
		-- na espada o preenchimento é do corte rápido e a borda é do gigante
		local strong = math.clamp(((readyAt.charged or 0) - now) / (reload.charged or 1), 0, 1)
		Cooldown.set(buttons[index], `{index} · {item.name}`, (readyAt[item.id] or 0) - now, reload[item.id] or 1, strong)
	end
	local id = SPELLS[selected].id
	local held = if pressedAt then now - pressedAt else 0
	local help = SPELLS[selected].hint
	if touch then
		help = string.gsub(string.gsub(help, "Clique", "Toque"), "clique", "toque")
		help = string.gsub(help, "segure para o gigante", "segure o dedo para o gigante")
		help = string.gsub(help, "com o mouse", "com o dedo")
	end
	hint.Text = if held >= Config.Slash.HoldToCharge then "Carregado!" elseif held > 0.2 then "Carregando..." else help
	chargeButton.Visible = touch and id == "slash"
	chargeButton.Text = if charging then "Corte gigante: toque no alvo" else "Armar corte gigante"
	local target: Vector3?, normal: Vector3? = nil, nil
	if UserInputService.MouseEnabled then
		target, normal = aim(UserInputService:GetMouseLocation())
	elseif touchAim and now < lanceUntil then
		target, normal = aim(touchAim)
	end
	-- enquanto o feixe está ligado, a mira é enviada ao servidor
	if target and now < lanceUntil and now - lastAim > 0.1 then
		lastAim = now
		action:FireServer("aim", target)
	end
	local root = rootPart()
	local shown = false
	-- o servidor é de um mago só; quem chega depois é avisado
	local owner = workspace:GetAttribute("Runner")
	busy.Visible = mode() ~= "menu" and owner ~= nil and owner ~= player.UserId
	local playing = mode() ~= "menu" and not busy.Visible
	for _, button in buttons do
		button.Visible = playing
	end
	hint.Visible = playing
	blinkButton.Visible = playing and Shop.hasItem(profile, "teleport")
	local wait = blinkReady - now
	blinkButton.BackgroundColor3 = Color3.fromRGB(22, 18, 22)
	Cooldown.set(blinkButton, if blinking then "Toque no destino" elseif touch then "Teleporte" else "Teleporte (Q)", wait, blinkReload)
	cityButton.Visible = playing and mode() == "treino"
	shopButton.Visible = playing
	resetButton.Visible = playing
	menuButton.Visible = playing
	menuButton.Text = if os.clock() - leaveAsked < 3 then "Sair mesmo?" else "Menu"
	if not playing or workspace:GetAttribute("PhaseDone") or ShopUi.isOpen() or CityUi.isOpen() then
		marker.Parent = nil
		Sigil.hide()
		return
	end
	-- o marcador segue a cor do conjunto, nunca a forma
	local style = Fx.style()
	local marked = style and Color3.fromRGB(style.marker[1], style.marker[2], style.marker[3])
	if target and (id == "slash" or id == "lance" or id == "hurricane") and root then
		-- prévia da linha do corte
		local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
		if flat.Magnitude > 1 then
			local S = Config.Slash
			local width, length = stat(id, "Radius"), stat(id, "Range")
			if id == "slash" then
				if held >= S.HoldToCharge then
					width, length = width * 1.6, length * 2.2
				end
			else
				width *= 2
			end
			-- a linha fica no chão, mesmo apontando para o alto de uma parede
			local from = Vector3.new(root.Position.X, root.Position.Y - 2.6, root.Position.Z) + flat.Unit * S.Start
			marker.Color = Color3.fromRGB(255, 180, 80)
			marker.Shape = Enum.PartType.Block
			marker.Size = Vector3.new(width, 0.2, length)
			marker.CFrame = CFrame.lookAt(from + flat.Unit * length / 2, from + flat.Unit * length)
			-- o símbolo fica no ponto mirado, sobre a faixa
			local size = math.clamp(width * 0.5, 4, 12)
			local along = math.clamp(flat.Magnitude - S.Start, size + 2, math.max(length - size, size + 2))
			local tip = from + flat.Unit * along + Vector3.new(0, 0.3, 0)
			Sigil.show(id, size, false, CFrame.lookAt(tip, tip + flat.Unit), false, marked)
			shown = true
		end
	elseif target then
		local radius = stat(id, "Radius") * (if id == "meteor" then 0.55 else 1)
		-- vermelho quando o alvo está além do alcance
		local far = root and (target - root.Position).Magnitude > stat(id, "Range")
		marker.Transparency = 0.9
		marker.Color = if far then Color3.fromRGB(230, 60, 50) else Color3.fromRGB(255, 180, 80)
		-- o aviso também em texto, para não depender só da cor
		if far then
			hint.Text = "Fora do alcance"
		end
		marker.Shape = Enum.PartType.Cylinder
		marker.Size = Vector3.new(0.2, radius * 2, radius * 2)
		-- encosta na face apontada (chão ou parede); o meteoro sempre marca o chão
		local point, face = target, normal or Vector3.yAxis
		if id == "meteor" then
			local down = RaycastParams.new()
			down.FilterType = Enum.RaycastFilterType.Include
			down.FilterDescendantsInstances = { workspace.Terrain }
			local ground = workspace:Raycast(Vector3.new(target.X, Config.Map.MaxY, target.Z), Vector3.yAxis * -400, down)
			point, face = if ground then ground.Position else target, Vector3.yAxis
		end
		local spot = point + face * 0.35
		marker.CFrame = CFrame.lookAt(spot, spot + face) * CFrame.Angles(0, math.rad(90), 0)
		-- o círculo mágico tem o tamanho real do golpe
		Sigil.show(id, math.max(radius, 4), true, Sigil.place(spot + face * 0.2, face), far == true, marked)
		shown = true
	end
	if not shown then
		Sigil.hide()
	end
	local where = if shown then workspace else nil
	if marker.Parent ~= where then
		marker.Parent = where
	end
end)

local swings: { [Player]: number } = {}
event.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, e: any, f: any, g: any)
	if kind == "toast" then
		toast.Text = a
		toast.Visible = true
		toastUntil = os.clock() + 7
		task.delay(7.1, function()
			if os.clock() >= toastUntil then
				toast.Visible = false
			end
		end)
		Sound.play("click", nil, 2, 1.6)
	elseif kind == "gain" then
		if a then
			Numbers.gain(a, b)
		end
		-- a carteira pisca ao subir
		wallet.TextColor3 = Color3.fromRGB(255, 205, 70)
		task.delay(0.35, function()
			wallet.TextColor3 = Color3.fromRGB(246, 236, 220)
		end)
	elseif kind == "life" then
		Numbers.life(a)
	elseif kind == "blink" then
		Fx.blink(b, c)
		Sound.play("click", nil, 3, 0.6)
	elseif kind == "warn" then
		animate(b, "meteor")
		Fx.warn(a, b, c)
	elseif kind == "impact" then
		Fx.impact(a, b, d)
		percent = c
		refresh()
	elseif kind == "slash" then
		-- o combo alterna os três golpes
		swings[f] = (swings[f] or 0) % 3 + 1
		if f ~= player then
			animate(f, if c then "charged" else `slash{swings[f]}`)
		end
		Fx.slash(a, b, c, d, g)
		percent = e
		refresh()
	elseif kind == "fireball" then
		if a ~= player then
			animate(a, "fire")
		end
		-- a bola nasce onde a ponta do cajado está nesta tela
		local tip = Fx.tip(a)
		Fx.fireball(if tip then tip.Position else b, c, d, e)
	elseif kind == "burst" then
		Fx.burst(a, b, c)
		percent = d
		refresh()
	elseif kind == "profile" then
		profile = a
		slots()
		ShopUi.update(profile, b)
		if b then
			Sound.play("click", nil, 2, 1.4)
		end
		action:FireServer("select", SPELLS[selected].id)
	elseif kind == "charge" then
		animate(a, "bolt")
		Fx.charge(a, Config.Bolt.Warning, 1.2 + Fx.growth("bolt", b) * 4, Color3.fromRGB(190, 220, 255))
	elseif kind == "channel" then
		animate(a, "lance")
		-- o orbe de carga mostra o tamanho do feixe que vem
		Fx.charge(a, Config.Lance.Channel, b * 0.7, Color3.fromRGB(255, 205, 80))
	elseif kind == "tornado" then
		animate(e, "hurricane")
		Storm.startTornado(a, b, c, d, f)
	elseif kind == "tornadoEnd" then
		Storm.stopTornado(a)
	elseif kind == "step" then
		Fx.scatter(a)
		percent = b
		refresh()
	elseif kind == "beamStart" or kind == "beam" then
		if kind == "beamStart" then
			Storm.startBeam(a, b, e.X, e.Y)
			Fx.rumble(Vector3.zero, 2, Color3.fromRGB(255, 235, 180))
		else
			Storm.aimBeam(a, b)
		end
		Fx.scatter(c)
		percent = d
		refresh()
	elseif kind == "beamEnd" then
		Storm.stopBeam(a)
	elseif kind == "bolt" then
		Fx.bolt(a, b, c, e)
		percent = d
		refresh()
	elseif kind == "reset" then
		Fx.reset()
		Storm.reset()
		Numbers.clear()
		lanceUntil = 0
		percent = 0
		table.clear(readyAt)
		blinkReady = 0
		refresh()
	end
end)

-- painel da rodada: relógio no alto e resultado ao atingir a meta
local clock = text("TextLabel", UDim2.new(0.5, 0, 0, 58), UDim2.fromOffset(300, 34), Vector2.new(0.5, 0))
local result = text("TextButton", UDim2.fromScale(0.5, 0.4), UDim2.fromOffset(460, 190), Vector2.new(0.5, 0.5))
result.Visible = false
result.TextSize = 22
local finishedAt = 0
result.Activated:Connect(function()
	-- o clique do último ataque não pula o resultado
	if os.clock() - finishedAt < 1.5 then
		return
	end
	if not racing() then
		action:FireServer("reset")
	elseif workspace:GetAttribute("RunDone") then
		action:FireServer("menu")
	else
		action:FireServer("next")
	end
end)

local function minutes(seconds: number): string
	return string.format("%d:%04.1f", math.floor(seconds / 60), seconds % 60)
end

RunService.RenderStepped:Connect(function()
	local started = workspace:GetAttribute("RoundStart") :: number?
	local finished = workspace:GetAttribute("RoundTime") :: number?
	clock.Text = if finished
		then minutes(finished)
		elseif started then minutes(workspace:GetServerTimeNow() - started)
		else "Atire para começar"
	if finished and finishedAt == 0 then
		finishedAt = os.clock()
		-- uma nota por estrela
		for note = 1, (workspace:GetAttribute("RoundStars") :: number?) or 1 do
			task.delay(note * 0.25, Sound.play, "click", nil, 3, 0.7 + note * 0.3)
		end
	elseif not finished then
		finishedAt = 0
	end
	-- com a loja aberta o resultado sai da frente
	result.Visible = finished ~= nil and not ShopUi.isOpen()
	local running = racing()
	local total = (workspace:GetAttribute("RunTotal") :: number?) or 0
	if running and not finished then
		-- tempo da run: fases fechadas mais a atual
		local current = if started then workspace:GetServerTimeNow() - started else 0
		clock.Text = if started or total > 0 then `{clock.Text} · run {minutes(total + current)}` else clock.Text
	end
	if finished then
		local stars = (workspace:GetAttribute("RoundStars") :: number?) or 1
		local record = (workspace:GetAttribute("RoundBest") :: number?) or finished
		local head = `{string.rep("★", stars)}{string.rep("☆", 3 - stars)}\n`
			.. `Fase {minutes(finished)} · recorde {minutes(record)} · bônus \$`
			.. `{(workspace:GetAttribute("RoundBonus") :: number?) or 0}\n`
		if not running then
			result.Text = `CIDADE DESTRUÍDA!\n{head}clique para jogar de novo`
		elseif workspace:GetAttribute("RunDone") then
			local best = (workspace:GetAttribute("RunBest") :: number?) or total
			local note = if workspace:GetAttribute("RunValid")
				then `melhor run {minutes(best)}`
				else "fora do ranking (fase reiniciada ou teste)"
			local title = if mode() == "diario" then "DESAFIO DO DIA CONCLUÍDO!" else "RUN CONCLUÍDA!"
			result.Text = `{title}\n{head}Tempo total {minutes(total)}\n{note}\nclique para voltar ao menu`
		else
			local kept = if mode() == "desafio" then "Upgrades zerados" else "Upgrades zerados, armas mantidas"
			result.Text = `FASE CONCLUÍDA!\n{head}{kept}\n`
				.. (if touch then "Loja para comprar · toque aqui para seguir" else "B compra · clique aqui para a próxima fase")
		end
	end
end)

if not touch then
	local help = text("TextLabel", UDim2.fromOffset(16, 144), UDim2.fromOffset(190, 124), Vector2.zero)
	help.TextSize = 13
	help.BackgroundTransparency = 0.45
	help.TextXAlignment = Enum.TextXAlignment.Left
	help.Text = "  1-6  armas\n  B  loja\n  Q  teleporte\n  C  cidades\n  R  reiniciar\n  M  som · T  tremor"
end

action:FireServer("hello")

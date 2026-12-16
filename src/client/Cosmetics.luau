--!strict
-- Rastros, selo de apoiador e efeitos de vitória. Cada cliente desenha os de todos.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Cosmetics = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- cores do rastro e, nas partículas, para onde elas vão (negativo cai)
local TRAILS: { [string]: { a: Color3, b: Color3, drift: number, glow: number, size: number } } = {
	brasas = { a = rgb(255, 170, 50), b = rgb(200, 50, 20), drift = 6, glow = 1, size = 0.45 },
	neve = { a = rgb(255, 255, 255), b = rgb(170, 215, 255), drift = -4, glow = 0.4, size = 0.4 },
	folhas = { a = rgb(150, 210, 80), b = rgb(120, 90, 40), drift = -6, glow = 0, size = 0.55 },
	veterano = { a = rgb(130, 190, 255), b = rgb(60, 80, 200), drift = 3, glow = 0.8, size = 0.5 },
	apoiador = { a = rgb(255, 214, 90), b = rgb(255, 120, 200), drift = 4, glow = 1, size = 0.6 },
	faiscas = { a = rgb(255, 245, 150), b = rgb(255, 120, 40), drift = -8, glow = 1, size = 0.3 },
	desafiante = { a = rgb(255, 90, 90), b = rgb(120, 20, 60), drift = 2, glow = 0.7, size = 0.5 },
	aurora = { a = rgb(100, 255, 190), b = rgb(170, 110, 255), drift = 5, glow = 1, size = 0.55 },
}

local emitters: { [ParticleEmitter]: BasePart } = {}

local function dress(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end
	for _, item in root:GetChildren() do
		if item.Name == "Rastro" then
			item:Destroy()
		end
	end
	local style = TRAILS[player:GetAttribute("Rastro") or ""]
	if style then
		local function point(y: number): Attachment
			local attachment = Instance.new("Attachment")
			attachment.Name = "Rastro"
			attachment.Position = Vector3.new(0, y, 0.6)
			attachment.Parent = root
			return attachment
		end
		local top, bottom = point(0.6), point(-2.2)
		local trail = Instance.new("Trail")
		trail.Name = "Rastro"
		trail.Attachment0, trail.Attachment1 = top, bottom
		trail.Color = ColorSequence.new(style.a, style.b)
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.LightEmission = style.glow
		trail.Lifetime = 0.6
		trail.MinLength = 0.2
		trail.Parent = root
		local bits = Instance.new("ParticleEmitter")
		bits.Name = "Rastro"
		bits.Color = ColorSequence.new(style.a, style.b)
		bits.LightEmission = style.glow
		bits.Size = NumberSequence.new(style.size, 0)
		bits.Lifetime = NumberRange.new(0.5, 1)
		bits.Speed = NumberRange.new(1, 3)
		bits.SpreadAngle = Vector2.new(60, 60)
		bits.Acceleration = Vector3.new(0, style.drift, 0)
		bits.Rate = 24
		bits.Enabled = false
		bits.Parent = bottom
		emitters[bits] = root
	end
	local head = character:FindFirstChild("Head")
	local old = head and head:FindFirstChild("Selo")
	if old then
		old:Destroy()
	end
	if head and player:GetAttribute("Apoiador") then
		local gui = Instance.new("BillboardGui")
		gui.Name = "Selo"
		gui.Size = UDim2.fromOffset(150, 22)
		gui.StudsOffset = Vector3.new(0, 4.2, 0)
		gui.MaxDistance = 250
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.TextColor3 = rgb(255, 214, 90)
		text.TextStrokeTransparency = 0.3
		text.Font = Enum.Font.GothamBlack
		text.TextSize = 16
		text.Text = "{store.badge}"
		text.Parent = gui
		gui.Parent = head
	end
end

local function spark(position: Vector3, size: Vector3, color: Color3, shape: Enum.PartType, goal: CFrame, seconds: number, from: CFrame?)
	local part = Instance.new("Part")
	part.Name = "Festa"
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = from or CFrame.new(position)
	part.Parent = workspace
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal, Transparency = 1 }):Play()
	Debris:AddItem(part, seconds + 0.1)
end

local CONFETTI = { rgb(255, 90, 90), rgb(255, 205, 70), rgb(90, 220, 255), rgb(170, 120, 255), rgb(120, 255, 140) }

local WINS: { [string]: (Vector3) -> () } = {
	fogos = function(center)
		for burst = 0, 4 do
			task.delay(burst * 0.35, function()
				local at = center + Vector3.new(math.random(-18, 18), math.random(8, 16), math.random(-18, 18))
				local color = CONFETTI[burst + 1]
				for _ = 1, 26 do
					local way = Random.new():NextUnitVector() * math.random(7, 12)
					spark(at, Vector3.one * 0.8, color, Enum.PartType.Ball, CFrame.new(at + way), 1)
				end
			end)
		end
	end,
	moedas = function(center)
		for index = 1, 60 do
			task.delay(index * 0.03, function()
				local from = CFrame.new(center + Vector3.new(math.random(-12, 12), 14, math.random(-12, 12)))
				local goal = (from - Vector3.new(0, 17, 0)) * CFrame.Angles(math.random() * 8, math.random() * 8, 0)
				spark(from.Position, Vector3.new(0.25, 1.1, 1.1), rgb(255, 200, 60), Enum.PartType.Cylinder, goal, 1.3, from)
			end)
		end
	end,
	confete = function(center)
		for index = 1, 80 do
			task.delay(index * 0.02, function()
				local from = CFrame.new(center + Vector3.new(math.random(-12, 12), 12, math.random(-12, 12)))
				local goal = (from - Vector3.new(0, 14, 0)) * CFrame.Angles(math.random() * 9, math.random() * 9, math.random() * 9)
				spark(from.Position, Vector3.new(0.7, 0.1, 0.45), CONFETTI[index % #CONFETTI + 1], Enum.PartType.Block, goal, 1.8, from)
			end)
		end
	end,
	podio = function(center)
		for index = 1, 36 do
			task.delay(index * 0.05, function()
				local from = CFrame.new(center + Vector3.new(math.random(-14, 14), 16, math.random(-14, 14)))
				for turn = 0, 1 do
					local tilted = from * CFrame.Angles(0, 0, math.rad(45 * turn))
					spark(from.Position, Vector3.new(1.4, 1.4, 0.2), rgb(255, 240, 170), Enum.PartType.Block, (tilted - Vector3.new(0, 18, 0)) * CFrame.Angles(0, 4, 0), 1.6, tilted)
				end
			end)
		end
	end,
}

-- efeito de vitória em volta do próprio jogador (também usado na prévia)
function Cosmetics.celebrate(id: string)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local effect = WINS[id]
	if root and effect then
		effect(root.Position)
	end
end

local function watch(player: Player)
	for _, attribute in { "Rastro", "Apoiador" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			dress(player)
		end)
	end
	local function joined(character: Model)
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Head", 10)
		dress(player)
	end
	player.CharacterAdded:Connect(joined)
	if player.Character then
		task.spawn(joined, player.Character)
	end
end

function Cosmetics.start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	-- partículas só enquanto se anda
	RunService.Heartbeat:Connect(function()
		for bits, root in emitters do
			if not bits.Parent then
				emitters[bits] = nil
				continue
			end
			local velocity = root.AssemblyLinearVelocity
			bits.Enabled = Vector3.new(velocity.X, 0, velocity.Z).Magnitude > 6
		end
	end)
	workspace:GetAttributeChangedSignal("RoundTime"):Connect(function()
		if workspace:GetAttribute("RoundTime") then
			Cosmetics.celebrate(Players.LocalPlayer:GetAttribute("Vitoria") or "")
		end
	end)
end

return Cosmetics

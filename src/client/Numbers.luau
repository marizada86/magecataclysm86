--!strict
-- O que o golpe rendeu (dano e ouro) e a vida dos prédios atingidos.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Localize = require(script.Parent:WaitForChild("Localize"))
local Currency = require(game:GetService("ReplicatedStorage"):WaitForChild("CataShared"):WaitForChild("Currency"))

local Numbers = {}

local BARS = 8 -- no máximo na tela
local MERGE = 0.45 -- golpes contínuos somam no mesmo número

type Popup = { anchor: Attachment, damage: TextLabel, gold: TextLabel, icon: ImageLabel?, total: number, at: number }
type Bar = { anchor: Attachment, gui: BillboardGui, fill: Frame, until_: number }

local latest: Popup? = nil
local bars: { [number]: Bar } = {}

local function anchor(position: Vector3): Attachment
	local point = Instance.new("Attachment")
	point.Name = "Aviso"
	point.Parent = workspace.Terrain
	point.WorldPosition = position
	return point
end

local function billboard(parent: Attachment, width: number, height: number): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(width, height)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 700
	-- fica no mundo, fora do PlayerGui: precisa ser traduzido à parte
	Localize.watch(gui)
	gui.Parent = parent
	return gui
end

local function line(gui: BillboardGui, y: number, color: Color3, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromScale(0, y)
	text.Size = UDim2.fromScale(1, 0.5)
	text.BackgroundTransparency = 1
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.2
	text.Font = Enum.Font.GothamBlack
	text.TextSize = size
	text.Parent = gui
	return text
end

function Numbers.gain(position: Vector3, amount: number)
	local now = os.clock()
	local popup = latest
	if not popup or now - popup.at > MERGE or (popup.anchor.WorldPosition - position).Magnitude > 40 then
		local point = anchor(position + Vector3.new(0, 1, 0))
		local gui = billboard(point, 220, 56)
		popup = {
			anchor = point,
			damage = line(gui, 0, Color3.fromRGB(255, 255, 255), 24),
			gold = line(gui, 0.5, Color3.fromRGB(255, 205, 70), 22),
			icon = nil,
			total = 0,
			at = now,
		}
		latest = popup
		TweenService:Create(gui, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { StudsOffset = Vector3.new(0, 3, 0) }):Play()
		task.delay(1.4, point.Destroy, point)
	end
	local current = popup :: Popup
	current.total += amount
	current.at = now
	current.damage.Text = `\{num.damage:{current.total}}`
	if Currency.Icon == "" then
		-- sem a imagem enviada ao Roblox ainda: o nome faz o papel da moeda
		current.gold.Text = `+{Currency.label(current.total)}`
	else
		-- "+12" com a moeda logo depois do número
		current.gold.Text = `+{Currency.format(current.total)}`
		local icon = current.icon
		if not icon then
			icon = Instance.new("ImageLabel")
			icon.Name = "Moeda"
			icon.BackgroundTransparency = 1
			icon.Image = Currency.Icon
			icon.Size = UDim2.fromOffset(24, 24)
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Parent = current.gold
			current.icon = icon
		end
		if icon then
			icon.Position = UDim2.new(0.5, current.gold.TextBounds.X / 2 + 4, 0.5, 0)
		end
	end
end

local function drop(id: number)
	local bar = bars[id]
	if bar then
		bar.anchor:Destroy()
		bars[id] = nil
	end
end

-- só as barras mais perto do jogador ficam ligadas
local function limit()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local list = {}
	for _, bar in bars do
		table.insert(list, bar)
	end
	table.sort(list, function(a, b)
		return (a.anchor.WorldPosition - root.Position).Magnitude < (b.anchor.WorldPosition - root.Position).Magnitude
	end)
	for index, bar in list do
		bar.gui.Enabled = index <= BARS
	end
end

function Numbers.life(list: { { id: number, fraction: number, position: Vector3 } })
	local now = os.clock()
	for _, item in list do
		local bar = bars[item.id]
		if not bar then
			local point = anchor(item.position + Vector3.new(0, 4, 0))
			local gui = billboard(point, 90, 10)
			local back = Instance.new("Frame")
			back.Size = UDim2.fromScale(1, 1)
			back.BackgroundColor3 = Color3.fromRGB(20, 16, 20)
			back.BorderSizePixel = 1
			back.Parent = gui
			local fill = Instance.new("Frame")
			fill.BorderSizePixel = 0
			fill.Parent = back
			bar = { anchor = point, gui = gui, fill = fill, until_ = 0 }
			bars[item.id] = bar
		end
		local current = bar :: Bar
		current.fill.Size = UDim2.fromScale(item.fraction, 1)
		-- verde quando inteiro, vermelho quando quase caindo
		current.fill.BackgroundColor3 = Color3.fromHSV(item.fraction * 0.33, 0.8, 0.95)
		current.until_ = now + (if item.fraction <= 0 then 0.8 else 4)
		task.delay(current.until_ - now + 0.05, function()
			if bars[item.id] == current and os.clock() >= current.until_ then
				drop(item.id)
			end
		end)
	end
	limit()
end

function Numbers.clear()
	for id in bars do
		drop(id)
	end
	if latest then
		latest.anchor:Destroy()
		latest = nil
	end
end

return Numbers

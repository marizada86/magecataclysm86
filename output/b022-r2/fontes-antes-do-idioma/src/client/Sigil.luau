--!strict
-- Desenha os símbolos: nos botões (quadros girados) e no chão (peças de neon).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Symbols = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Symbols"))

local Sigil = {}

local function tint(id: string): Color3
	local color = Symbols.List[id].color
	return Color3.fromRGB(color[1], color[2], color[3])
end

Sigil.color = tint

-- ícone quadrado de lado size, centrado em position
function Sigil.icon(parent: GuiObject, id: string, position: UDim2, size: number): Frame?
	local symbol = Symbols.List[id]
	if not symbol then
		return nil
	end
	local icon = Instance.new("Frame")
	icon.Name = "Simbolo"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = position
	icon.Size = UDim2.fromOffset(size, size)
	icon.BackgroundTransparency = 1
	icon.ZIndex = parent.ZIndex + 1
	local half = size / 2
	for _, stroke in symbol.strokes do
		local x1, y1 = stroke[1] * half, -stroke[2] * half
		local x2, y2 = stroke[3] * half, -stroke[4] * half
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.new(0.5, (x1 + x2) / 2, 0.5, (y1 + y2) / 2)
		line.Size = UDim2.fromOffset(math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 1, math.max(2, size / 11))
		line.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
		line.BackgroundColor3 = tint(id)
		line.BorderSizePixel = 0
		line.ZIndex = icon.ZIndex
		line.Parent = icon
	end
	icon.Parent = parent
	return icon
end

-- círculo mágico deitado: X para a direita, Y é a face, o topo do desenho é -Z
local circle: Model? = nil
local drawn = ""
local RING = 28

local function build(id: string, radius: number, ring: boolean): Model
	local model = Instance.new("Model")
	model.Name = "Sigilo"
	local root = Instance.new("Part")
	root.Name = "Centro"
	root.Size = Vector3.one * 0.05
	root.Transparency = 1
	local thick = math.clamp(radius * 0.06, 0.3, 1.5)
	local function add(part: BasePart)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = model
	end
	add(root)
	local function line(x1: number, y1: number, x2: number, y2: number, name: string)
		local a, b = Vector3.new(x1, 0, -y1), Vector3.new(x2, 0, -y2)
		local part = Instance.new("Part")
		part.Name = name
		part.Material = Enum.Material.Neon
		part.Transparency = 0.2
		part.Size = Vector3.new(thick, 0.2, (b - a).Magnitude + thick * 0.6)
		part.CFrame = CFrame.lookAt((a + b) / 2, b)
		add(part)
	end
	local inner = if ring then radius * 0.62 else radius
	for _, stroke in Symbols.List[id].strokes do
		line(stroke[1] * inner, stroke[2] * inner, stroke[3] * inner, stroke[4] * inner, "Traco")
	end
	if ring then
		for step = 1, RING do
			local a, b = (step - 1) / RING * math.pi * 2, step / RING * math.pi * 2
			line(math.cos(a) * radius, math.sin(a) * radius, math.cos(b) * radius, math.sin(b) * radius, "Anel")
		end
	end
	model.PrimaryPart = root
	return model
end

function Sigil.hide()
	if circle then
		circle.Parent = nil
	end
end

-- far pinta de vermelho: alvo além do alcance
function Sigil.show(id: string, radius: number, ring: boolean, place: CFrame, far: boolean, style: Color3?)
	local key = `{id} {math.floor(radius * 2 + 0.5)} {ring} {far} {style}`
	if not circle or drawn ~= key then
		if circle then
			circle:Destroy()
		end
		local model = build(id, radius, ring)
		local color = if far then Color3.fromRGB(230, 60, 50) else style or tint(id)
		for _, part in model:GetChildren() do
			(part :: BasePart).Color = color
		end
		circle, drawn = model, key
	end
	local current = circle :: Model
	current:PivotTo(place)
	if current.Parent ~= workspace then
		current.Parent = workspace
	end
end

-- pose sobre uma face; no chão o topo do desenho aponta para longe da câmera
function Sigil.place(point: Vector3, face: Vector3): CFrame
	local look = workspace.CurrentCamera.CFrame.LookVector
	local up = if math.abs(face.Y) > 0.7 then Vector3.new(look.X, 0, look.Z) else Vector3.yAxis
	local top = up - face * up:Dot(face)
	top = if top.Magnitude < 0.01 then Vector3.zAxis else top.Unit
	return CFrame.fromMatrix(point, top:Cross(face), face, -top)
end

return Sigil

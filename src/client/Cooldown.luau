--!strict
-- A recarga preenche o botão: escurece no golpe e enche de baixo para cima na cor da magia.
local TweenService = game:GetService("TweenService")

local Cooldown = {}

local CREAM = Color3.fromRGB(246, 236, 220)

local function round(item: Instance)
	Instance.new("UICorner").Parent = item
end

local function write(button: GuiButton, name: string, position: UDim2, size: UDim2, textSize: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = position
	text.Size = size
	text.BackgroundTransparency = 1
	text.TextColor3 = CREAM
	text.TextStrokeTransparency = 0.3
	text.Font = Enum.Font.GothamBold
	text.TextSize = textSize
	text.ZIndex = 3
	text.Parent = button
	return text
end

-- o texto do botão vai para um rótulo próprio, para ficar por cima do preenchimento
function Cooldown.build(button: TextButton, color: Color3, label: UDim2, charged: boolean?)
	button.Text = ""
	local fill = Instance.new("Frame")
	fill.Name = "Recarga"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = color
	fill.BackgroundTransparency = 0.45
	fill.BorderSizePixel = 0
	fill.Visible = false
	round(fill)
	fill.Parent = button
	write(button, "Nome", label, UDim2.new(1, -6, 0, 16), 14)
	write(button, "Segundos", UDim2.new(0.5, 0, 0.5, 4), UDim2.new(1, 0, 0, 20), 19).ZIndex = 4
	if charged then
		-- a borda enche para o segundo golpe
		local stroke = Instance.new("UIStroke")
		stroke.Name = "Borda"
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = Color3.fromRGB(255, 235, 160)
		stroke.Thickness = 3
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = -90
		gradient.Parent = stroke
		stroke.Parent = button
	end
end

local function flash(button: TextButton)
	local light = Instance.new("Frame")
	light.Size = UDim2.fromScale(1, 1)
	light.BackgroundColor3 = Color3.new(1, 1, 1)
	light.BackgroundTransparency = 0.4
	light.BorderSizePixel = 0
	light.ZIndex = 2
	round(light)
	light.Parent = button
	TweenService:Create(light, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	task.delay(0.35, light.Destroy, light)
end

local function ratio(left: number, total: number): number
	return math.clamp(left / math.max(total, 0.01), 0, 1)
end

-- left e total em segundos; strong é o golpe da borda
function Cooldown.set(button: TextButton, label: string, left: number, total: number, strong: number?)
	local fill = button:FindFirstChild("Recarga") :: Frame?
	if not fill then
		return
	end
	local waiting = left > 0.05
	if fill.Visible and not waiting then
		flash(button)
	end
	fill.Visible = waiting
	fill.Size = UDim2.fromScale(1, 1 - ratio(left, total))
	if waiting then
		button.BackgroundColor3 = Color3.fromRGB(6, 5, 8)
	end
	local name = button:FindFirstChild("Nome") :: TextLabel
	name.Text = label
	local seconds = button:FindFirstChild("Segundos") :: TextLabel
	seconds.Text = if left > 0.5 then `{math.ceil(left)}s` else ""
	local stroke = button:FindFirstChild("Borda") :: UIStroke?
	if stroke then
		local done = 1 - (strong or 0)
		local gradient = stroke:FindFirstChildOfClass("UIGradient") :: UIGradient
		if done >= 1 then
			gradient.Transparency = NumberSequence.new(0)
		else
			local edge = math.clamp(done, 0.001, 0.997)
			gradient.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(edge, 0),
				NumberSequenceKeypoint.new(edge + 0.001, 0.85),
				NumberSequenceKeypoint.new(1, 0.85),
			})
		end
	end
end

return Cooldown

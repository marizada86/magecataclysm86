--!strict
-- Tela inicial. Só pede o modo; quem começa a run é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent

local MenuUi = {}

local panel: Frame

local function line(order: number, content: string, shade: Color3, click: (() -> ())?)
	local item = Instance.new("TextButton")
	item.Size = UDim2.new(1, -40, 0, 48)
	item.LayoutOrder = order
	item.BackgroundColor3 = shade
	item.BorderSizePixel = 0
	item.TextColor3 = Color3.fromRGB(246, 236, 220)
	item.Font = Enum.Font.GothamBold
	item.TextSize = 20
	item.Text = content
	item.AutoButtonColor = click ~= nil
	local corner = Instance.new("UICorner")
	corner.Parent = item
	if click then
		item.Activated:Connect(click)
	end
	item.Parent = panel
end

function MenuUi.create(gui: GuiObject)
	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(420, 360)
	panel.BackgroundColor3 = Color3.fromRGB(14, 12, 16)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.ZIndex = 6
	panel.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -40, 0, 56)
	title.LayoutOrder = 0
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(255, 160, 70)
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 34
	title.Text = "CATACLISMO"
	title.Parent = panel

	local ready, soon = Color3.fromRGB(150, 84, 46), Color3.fromRGB(52, 46, 52)
	line(1, "Jogar", ready, function()
		action:FireServer("play")
	end)
	line(2, "Desafios · em breve", soon, nil)
	line(3, "Treino", Color3.fromRGB(96, 62, 44), function()
		action:FireServer("train")
	end)
	line(4, "Skins · em breve", soon, nil)

	local function refresh()
		panel.Visible = (workspace:GetAttribute("Mode") or "menu") == "menu"
	end
	workspace:GetAttributeChangedSignal("Mode"):Connect(refresh)
	refresh()
end

function MenuUi.isOpen(): boolean
	return panel.Visible
end

return MenuUi

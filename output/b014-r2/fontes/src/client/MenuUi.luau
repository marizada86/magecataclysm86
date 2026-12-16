--!strict
-- Tela inicial. Só pede o modo; quem começa a run é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Players = game:GetService("Players")

local Shop = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Shop"))
local Skins = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Skins"))
local Sigil = require(script.Parent:WaitForChild("Sigil"))
local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent

local MenuUi = {}

local panel: Frame
local weapons: Frame
local wardrobe: Frame

local function line(parent: Frame, order: number, content: string, shade: Color3, click: (() -> ())?)
	local item = Instance.new("TextButton")
	item.Size = UDim2.new(1, -40, 0, 42)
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
	item.Parent = parent
	return item
end

local function window(gui: GuiObject, height: number, heading: string): Frame
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(420, height)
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
	title.Text = heading
	title.Parent = panel
	return panel
end

function MenuUi.create(gui: GuiObject)
	panel = window(gui, 340, "MageCataclysm86")
	weapons = window(gui, 440, "DESAFIOS")

	local ready, soon = Color3.fromRGB(150, 84, 46), Color3.fromRGB(52, 46, 52)
	line(panel, 1, "Jogar", ready, function()
		action:FireServer("play")
	end)
	line(panel, 2, "Desafios", ready, function()
		panel.Visible = false
		weapons.Visible = true
	end)
	line(panel, 3, "Treino", Color3.fromRGB(96, 62, 44), function()
		action:FireServer("train")
	end)
	line(panel, 4, "Skins", ready, function()
		panel.Visible = false
		wardrobe.Visible = true
	end)

	-- fica de lado, para o personagem aparecer vestido
	wardrobe = window(gui, 100 + (#Skins.List + 2) * 42, "SKINS")
	wardrobe.AnchorPoint = Vector2.new(0, 0.5)
	wardrobe.Position = UDim2.new(0, 16, 0.5, 0)
	wardrobe.Size = UDim2.fromOffset(330, wardrobe.Size.Y.Offset)
	local layout = wardrobe:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	layout.Padding = UDim.new(0, 4)

	local player = Players.LocalPlayer
	local slot = "skin"
	local choices: { [string]: TextButton } = {}
	local tab: TextButton
	local function paint()
		local current = player:GetAttribute(if slot == "skin" then "Skin" else "Conjunto") or Skins.Default
		tab.Text = if slot == "skin" then "Personagem  ·  ver armas" else "Armas e efeitos  ·  ver personagem"
		for _, skin in Skins.List do
			local choice = choices[skin.id]
			local name = if slot == "skin" then skin.name else skin.set
			local worn = skin.id == current
			choice.Text = if worn then `{name}  ✓` else name
			choice.BackgroundColor3 = if worn then ready else soon
		end
	end
	tab = line(wardrobe, 1, "", Color3.fromRGB(96, 62, 44), function()
		slot = if slot == "skin" then "set" else "skin"
		paint()
	end)
	tab.TextSize = 16
	for order, skin in Skins.List do
		local choice = line(wardrobe, order + 1, "", soon, function()
			action:FireServer("wear", slot, skin.id)
		end)
		choice.Size = UDim2.new(1, -40, 0, 38)
		choice.TextSize = 17
		choices[skin.id] = choice
	end
	line(wardrobe, #Skins.List + 2, "Voltar", soon, function()
		wardrobe.Visible = false
		panel.Visible = true
	end)
	player:GetAttributeChangedSignal("Skin"):Connect(paint)
	player:GetAttributeChangedSignal("Conjunto"):Connect(paint)
	paint()

	for order, item in Shop.Weapons do
		local choice = line(weapons, order, item.name, ready, function()
			action:FireServer("challenge", item.id)
		end)
		Sigil.icon(choice, item.id, UDim2.new(0, 26, 0.5, 0), 28)
	end
	line(weapons, #Shop.Weapons + 1, "Voltar", soon, function()
		weapons.Visible = false
		panel.Visible = true
	end)

	local function refresh()
		panel.Visible = (workspace:GetAttribute("Mode") or "menu") == "menu"
		weapons.Visible = false
		wardrobe.Visible = false
	end
	workspace:GetAttributeChangedSignal("Mode"):Connect(refresh)
	refresh()
end

function MenuUi.isOpen(): boolean
	return panel.Visible or weapons.Visible or wardrobe.Visible
end

return MenuUi

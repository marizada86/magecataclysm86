--!strict
-- Janela de cidades. Só mostra e pede; quem carrega é o servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Cities = require(shared_:WaitForChild("Cities"))
local Config = require(shared_:WaitForChild("Config"))
local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent
local player = Players.LocalPlayer

local CityUi = {}

local panel: Frame

local function hasPass(): boolean
	return player:GetAttribute("Passe") == true or Config.PassOwned
end

local function button(order: number, content: string, shade: Color3, click: (() -> ())?)
	local item = Instance.new("TextButton")
	item.Name = "Linha"
	item.Size = UDim2.new(1, -16, 0, 42)
	item.LayoutOrder = order
	item.BackgroundColor3 = shade
	item.BorderSizePixel = 0
	item.TextColor3 = Color3.fromRGB(246, 236, 220)
	item.Font = Enum.Font.GothamBold
	item.TextSize = 16
	item.Text = content
	item.AutoButtonColor = click ~= nil
	local corner = Instance.new("UICorner")
	corner.Parent = item
	if click then
		item.Activated:Connect(click)
	end
	item.Parent = panel
end

local function render()
	for _, child in panel:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
	local current = workspace:GetAttribute("City")
	for order, city in Cities.List do
		local locked = city.pass and not hasPass()
		local state = if city.id == current then "você está aqui" elseif locked then "game pass" else "viajar"
		local shade = if city.id == current
			then Color3.fromRGB(150, 84, 46)
			elseif locked then Color3.fromRGB(52, 46, 52)
			else Color3.fromRGB(120, 66, 40)
		button(order, `{city.name} · {state}`, shade, if locked or city.id == current
			then nil
			else function()
				action:FireServer("travel", city.id)
				panel.Visible = false
			end)
	end
	-- o passe de verdade só existe depois de publicar; no Studio dá para simular
	if not hasPass() and RunService:IsStudio() then
		button(#Cities.List + 1, "Simular game pass (só no Studio)", Color3.fromRGB(60, 80, 120), function()
			action:FireServer("simulatePass")
		end)
	end
end

function CityUi.create(gui: GuiObject)
	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(420, 270)
	panel.BackgroundColor3 = Color3.fromRGB(14, 12, 16)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.ZIndex = 5
	panel.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel
	local function refresh()
		if panel.Visible then
			render()
		end
	end
	player:GetAttributeChangedSignal("Passe"):Connect(refresh)
	workspace:GetAttributeChangedSignal("City"):Connect(refresh)
end

function CityUi.isOpen(): boolean
	return panel.Visible
end

function CityUi.toggle()
	panel.Visible = not panel.Visible
	if panel.Visible then
		render()
	end
end

return CityUi

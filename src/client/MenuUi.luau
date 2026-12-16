--!strict
-- Tela inicial. Só pede o modo; quem começa a run é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Shop"))
local Sigil = require(script.Parent:WaitForChild("Sigil"))
local StoreUi = require(script.Parent:WaitForChild("StoreUi"))
local Daily = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Daily"))
local Cities = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Cities"))
local Lang = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Lang"))
local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent

local MenuUi = {}

local panel: Frame
local weapons: Frame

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
	panel = window(gui, 390, "MageCataclysm86")
	weapons = window(gui, 440, "{menu.challengesTitle}")

	local ready, soon = Color3.fromRGB(150, 84, 46), Color3.fromRGB(52, 46, 52)
	line(panel, 1, "{menu.play}", ready, function()
		action:FireServer("play")
	end)
	line(panel, 2, "{menu.challenges}", ready, function()
		panel.Visible = false
		weapons.Visible = true
	end)
	local daily = line(panel, 3, "{menu.daily}", ready, function()
		action:FireServer("daily")
	end)
	daily.TextSize = 16
	local function today()
		local weapon, place = Daily.pick(Daily.day(workspace:GetServerTimeNow()))
		local city = Cities.find(place) :: Cities.City
		daily.Text = Lang.key("menu.dailyToday", (Shop.find(weapon) :: Shop.Weapon).short, city.name)
	end

	line(panel, 4, "{menu.practice}", Color3.fromRGB(96, 62, 44), function()
		action:FireServer("train")
	end)
	line(panel, 5, "{menu.skins}", ready, function()
		panel.Visible = false
		StoreUi.open()
	end)

	StoreUi.create(gui, function()
		panel.Visible = true
	end)

	for order, item in Shop.Weapons do
		local choice = line(weapons, order, item.name, ready, function()
			action:FireServer("challenge", item.id)
		end)
		Sigil.icon(choice, item.id, UDim2.new(0, 26, 0.5, 0), 28)
	end
	line(weapons, #Shop.Weapons + 1, "{common.back}", soon, function()
		weapons.Visible = false
		panel.Visible = true
	end)

	local function refresh()
		today()
		panel.Visible = (workspace:GetAttribute("Mode") or "menu") == "menu"
		weapons.Visible = false
		StoreUi.close()
	end
	workspace:GetAttributeChangedSignal("Mode"):Connect(refresh)
	refresh()
end

function MenuUi.isOpen(): boolean
	return panel.Visible or weapons.Visible or StoreUi.isOpen()
end

return MenuUi

--!strict
-- Janela da loja. Só mostra e pede; quem compra é o servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Shop"))
local Lang = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Lang"))
local Currency = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Currency"))
local WeaponStats = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("WeaponStats"))
local Movement = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Movement"))
local Sigil = require(script.Parent:WaitForChild("Sigil"))
local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent

local ShopUi = {}

local panel: Frame
local list: ScrollingFrame
local note: TextLabel
local current: Shop.Profile = Shop.newProfile()
local tabs: Frame
local tab = "loja" -- "loja", "mov" (personagem) ou a arma cuja aba está aberta
local owned: { [string]: boolean } = {}
local render: () -> ()

local function style(item: any, size: number)
	item.BackgroundColor3 = Color3.fromRGB(22, 18, 22)
	item.BorderSizePixel = 0
	item.TextColor3 = Color3.fromRGB(246, 236, 220)
	item.Font = Enum.Font.GothamBold
	item.TextSize = size
	local corner = Instance.new("UICorner")
	corner.Parent = item
end

local function row(order: number, title: string, label: string, enabled: boolean, click: (() -> ())?): TextButton
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -12, 0, 40)
	button.LayoutOrder = order
	button.Text = ""
	style(button, 16)
	button.BackgroundColor3 = if enabled then Color3.fromRGB(120, 66, 40) else Color3.fromRGB(52, 46, 52)
	button.AutoButtonColor = enabled
	for index, content in { title, label } do
		local text = Instance.new("TextLabel")
		text.Size = UDim2.new(0.5, -12, 1, 0)
		text.Position = UDim2.new((index - 1) * 0.5, if index == 1 then 12 else 0, 0, 0)
		text.BackgroundTransparency = 1
		text.TextXAlignment = if index == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		text.TextColor3 = button.TextColor3
		text.Font = Enum.Font.GothamBold
		text.TextSize = 16
		text.Text = content
		if index == 2 then
			-- o preço em Marizetes é longo: encolhe em vez de vazar
			text.TextScaled = true
			local limit = Instance.new("UITextSizeConstraint")
			limit.MaxTextSize = 16
			limit.MinTextSize = 8
			limit.Parent = text
		end
		text.Parent = button
	end
	if click then
		button.Activated:Connect(click)
	end
	button.Parent = list
	return button
end

local function renderTabs()
	for _, child in tabs:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	-- uma aba para a loja e uma para cada arma comprada, na ordem dos slots
	local entries = if current.locked then {} else { { id = "loja", label = "{shop.weapons}" } }
	for slot, id in current.weapons do
		local item = Shop.find(id) :: Shop.Weapon
		table.insert(entries, { id = id, label = `{slot} {item.short}` })
	end
	table.insert(entries, { id = "mov", label = "{shop.character}" })
	for order, entry in entries do
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1 / #entries, -4, 1, 0)
		button.LayoutOrder = order
		button.Text = entry.label
		style(button, 14)
		button.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 15
		limit.Parent = button
		button.BackgroundColor3 = if entry.id == tab then Color3.fromRGB(150, 84, 46) else Color3.fromRGB(40, 34, 40)
		button.Activated:Connect(function()
			tab = entry.id
			list.CanvasPosition = Vector2.zero
			render()
		end)
		button.Parent = tabs
	end
end

local UNITS: { [string]: string } = { Cooldown = " s" }

function render()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if tab ~= "mov" and not Shop.owns(current, tab) then
		tab = "loja"
	end
	-- no desafio não há loja de armas
	if current.locked and tab == "loja" then
		tab = current.weapons[1]
	end
	renderTabs()
	local order = 0
	-- símbolo da arma aberta, no canto do aviso
	local old = note:FindFirstChild("Simbolo")
	if old then
		old:Destroy()
	end
	Sigil.icon(note, tab, UDim2.new(0, 22, 0.5, 0), 26)
	local function add(title: string, label: string, enabled: boolean, click: (() -> ())?): TextButton
		order += 1
		return row(order, title, label, enabled, click)
	end
	if tab == "loja" then
		for _, item in Shop.Weapons do
			local slot = table.find(current.weapons, item.id)
			local button: TextButton
			if slot then
				button = add(item.name, Lang.key("shop.upgrades", slot), false, function()
					tab = item.id
					render()
				end)
			else
				button = add(item.name, Currency.label(item.price), current.money >= item.price, function()
					action:FireServer("buyWeapon", item.id)
				end)
			end
			-- o símbolo entra à esquerda e o nome anda para o lado
			local name = button:FindFirstChildOfClass("TextLabel") :: TextLabel
			name.Position += UDim2.fromOffset(30, 0)
			Sigil.icon(button, item.id, UDim2.new(0, 22, 0.5, 0), 26)
		end
		return
	end
	local function upgrade(id: string, attribute: string, values: { number }, prefix: string?)
		local level = Shop.level(current, id, attribute)
		local unit = UNITS[attribute] or ""
		local name = (Shop.AttributeNames :: any)[attribute]
		local title = if prefix
			then Lang.key("shop.levelOf", prefix, name, level, Shop.MaxLevel)
			else Lang.key("shop.level", name, level, Shop.MaxLevel)
		if level >= Shop.MaxLevel then
			add(title, Lang.key("shop.max", `{values[level]}{unit}`), false)
		else
			local cost = Shop.upgradeCost(id, level)
			add(title, `{values[level]} → {values[level + 1]}{unit} · {Currency.label(cost)}`, current.money >= cost, function()
				action:FireServer("upgrade", id, attribute)
			end)
		end
	end
	if tab == "mov" then
		for _, item in Shop.Movement do
			if not Shop.hasItem(current, item.id) then
				add(item.name, Currency.label(item.price), current.money >= item.price, function()
					action:FireServer("buyItem", item.id)
				end)
				continue
			end
			local prefix = if item.id == "speed" then nil else item.name
			for _, attribute in item.attributes do
				upgrade(item.id, attribute, (Movement.Stats :: any)[item.id][attribute], prefix)
			end
		end
		return
	end
	for _, attribute in Shop.Attributes do
		upgrade(tab, attribute, (WeaponStats :: any)[tab][attribute], nil)
	end
end

function ShopUi.create(gui: GuiObject)
	panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0, 600, 0, 360)
	panel.BackgroundColor3 = Color3.fromRGB(14, 12, 16)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.ZIndex = 5
	panel.Parent = gui

	note = Instance.new("TextLabel")
	note.Size = UDim2.new(1, -16, 0, 34)
	note.Position = UDim2.fromOffset(8, 8)
	style(note, 16)
	note.Parent = panel

	tabs = Instance.new("Frame")
	tabs.Position = UDim2.fromOffset(8, 48)
	tabs.Size = UDim2.new(1, -16, 0, 34)
	tabs.BackgroundTransparency = 1
	tabs.Parent = panel
	local row_ = Instance.new("UIListLayout")
	row_.FillDirection = Enum.FillDirection.Horizontal
	row_.Padding = UDim.new(0, 4)
	row_.SortOrder = Enum.SortOrder.LayoutOrder
	row_.Parent = tabs

	list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(8, 88)
	list.Size = UDim2.new(1, -16, 1, -96)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
end

function ShopUi.isOpen(): boolean
	return panel.Visible
end

function ShopUi.toggle()
	panel.Visible = not panel.Visible
	if panel.Visible then
		note.Text = "{shop.title}"
		render()
	end
end

function ShopUi.update(profile: Shop.Profile, message: string?)
	current = profile
	local now: { [string]: boolean } = {}
	for _, id in profile.weapons do
		-- arma recém-comprada já abre a aba dela
		if message and next(owned) and not owned[id] then
			tab = id
		end
		now[id] = true
	end
	owned = now
	if message then
		note.Text = message
	end
	render()
end

-- o dinheiro muda durante a rodada
function ShopUi.setMoney(money: number)
	current.money = money
	if panel.Visible then
		render()
	end
end

return ShopUi

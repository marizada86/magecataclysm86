--!strict
-- Tela Skins: experimentar, comprar (simulado no Studio) e vestir.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Store = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Store"))
local Lang = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Lang"))
local Cosmetics = require(script.Parent:WaitForChild("Cosmetics"))
local action = ReplicatedStorage:WaitForChild("CataAction") :: RemoteEvent

local StoreUi = {}

local TABS = {
	{ name = "{store.tab.skin}", slots = { "skin" } },
	{ name = "{store.tab.set}", slots = { "set" } },
	{ name = "{store.tab.effects}", slots = { "trail", "win" } },
	{ name = "{store.tab.supporter}", slots = { "supporter" } },
}
local WORN, IDLE = Color3.fromRGB(150, 84, 46), Color3.fromRGB(52, 46, 52)
local TAB, BUY = Color3.fromRGB(96, 62, 44), Color3.fromRGB(46, 128, 72)

local panel: Frame
local close: () -> ()

local function button(parent: Instance, content: string, shade: Color3, size: UDim2, click: () -> ()): TextButton
	local item = Instance.new("TextButton")
	item.Size = size
	item.BackgroundColor3 = shade
	item.BorderSizePixel = 0
	item.TextColor3 = Color3.fromRGB(246, 236, 220)
	item.Font = Enum.Font.GothamBold
	item.TextSize = 15
	item.TextWrapped = true
	item.Text = content
	Instance.new("UICorner").Parent = item
	item.Activated:Connect(click)
	item.Parent = parent
	return item
end

function StoreUi.create(gui: GuiObject, back: () -> ())
	local player = Players.LocalPlayer
	panel = Instance.new("Frame")
	-- fica de lado, para o personagem aparecer vestido
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 16, 0.5, 0)
	panel.Size = UDim2.new(0, 340, 0.92, 0)
	panel.BackgroundColor3 = Color3.fromRGB(14, 12, 16)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Visible = false
	panel.ZIndex = 6
	panel.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(340, 560)
	limit.Parent = panel

	local tabs = Instance.new("Frame")
	tabs.Position = UDim2.fromOffset(10, 10)
	tabs.Size = UDim2.new(1, -20, 0, 32)
	tabs.BackgroundTransparency = 1
	tabs.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(10, 50)
	list.Size = UDim2.new(1, -20, 1, -156)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local current = 1
	local picked: Store.Item? = nil
	local note = Instance.new("TextLabel")
	note.Position = UDim2.new(0, 10, 1, -100)
	note.Size = UDim2.new(1, -20, 0, 18)
	note.BackgroundTransparency = 1
	note.TextColor3 = Color3.fromRGB(190, 180, 200)
	note.Font = Enum.Font.Gotham
	note.TextSize = 12
	note.Parent = panel

	local buy: TextButton
	buy = button(panel, "", BUY, UDim2.new(1, -20, 0, 34), function()
		if picked and RunService:IsStudio() then
			action:FireServer("buy", picked.slot, picked.id)
		end
	end)
	buy.Position = UDim2.new(0, 10, 1, -80)
	local leave = button(panel, "{common.back}", IDLE, UDim2.new(1, -20, 0, 34), function()
		close()
		back()
	end)
	leave.Position = UDim2.new(0, 10, 1, -42)

	local function paint()
		local owned = Store.decode(player:GetAttribute("Posse"))
		for _, child in list:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		local order = 0
		for _, slot in TABS[current].slots do
			for _, item in Store.list(slot) do
				if not Store.visible(item, RunService:IsStudio()) and not Store.owns(owned, slot, item.id) then
					continue
				end
				order += 1
				local mine = Store.owns(owned, slot, item.id)
				local attribute = (Store.Attribute :: any)[slot]
				local worn = if attribute
					then (player:GetAttribute(attribute) or (Store.Default :: any)[slot]) == item.id
					else mine
				local label = item.name
				if mine then
					label ..= if worn then "  ✓" else ""
				elseif item.kind == "pass" then
					label ..= `  ·  {item.price} R$`
				else
					label ..= `  ·  {item.how}`
				end
				local row = button(list, label, if worn then WORN else IDLE, UDim2.new(1, -10, 0, 36), function()
					picked = item
					if slot ~= "supporter" then
						action:FireServer("wear", slot, item.id)
					end
					if slot == "win" then
						Cosmetics.celebrate(item.id)
					end
					paint()
				end)
				row.LayoutOrder = order
			end
		end
		local wanted = picked
		local selling = wanted ~= nil and wanted.kind == "pass" and not Store.owns(owned, wanted.slot, wanted.id)
		buy.Visible = selling
		if wanted and selling then
			buy.Text = if RunService:IsStudio()
				then Lang.key("store.buy", wanted.name, wanted.price)
				else "{store.closed}"
		end
		note.Text = if TABS[current].slots[1] == "supporter"
			then "{store.supporterInfo}"
			elseif selling then "{store.preview}"
			else "{store.looks}"
	end

	-- aba sem nada para mostrar fica de fora
	local shown = {}
	for _, tab in TABS do
		for _, slot in tab.slots do
			for _, item in Store.list(slot) do
				if Store.visible(item, RunService:IsStudio()) then
					shown[tab] = true
				end
			end
		end
	end
	local place = 0
	for index, tab in TABS do
		if not shown[tab] then
			continue
		end
		local item = button(tabs, tab.name, TAB, UDim2.new(0.25, -4, 1, 0), function()
			current = index
			picked = if tab.slots[1] == "supporter" then Store.find("supporter", "apoiador") else nil
			paint()
		end)
		item.TextSize = 13
		item.Position = UDim2.new(place * 0.25, 2, 0, 0)
		place += 1
	end

	for _, attribute in { "Skin", "Conjunto", "Rastro", "Vitoria", "Posse" } do
		player:GetAttributeChangedSignal(attribute):Connect(paint)
	end
	close = function()
		if panel.Visible then
			panel.Visible = false
			picked = nil
			-- tira a prévia do que não é do jogador
			action:FireServer("wearEnd")
		end
	end
	paint()
end

function StoreUi.open()
	panel.Visible = true
end

function StoreUi.close()
	close()
end

function StoreUi.isOpen(): boolean
	return panel.Visible
end

return StoreUi

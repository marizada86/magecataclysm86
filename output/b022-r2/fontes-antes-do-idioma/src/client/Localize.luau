--!strict
-- Troca os textos da tela para inglês sem que o resto do código precise saber.
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lang = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Lang"))

local Localize = {}

Localize.language = Lang.pick(LocalizationService.RobloxLocaleId)

type Item = { original: string, shown: string }
local items: { [any]: Item } = {}

local function apply(label: any)
	local item = items[label]
	item.shown = Lang.translate(item.original, Localize.language)
	if label.Text ~= item.shown then
		label.Text = item.shown
	end
end

local function bind(label: Instance)
	if not (label:IsA("TextLabel") or label:IsA("TextButton")) or items[label] then
		return
	end
	local text = label :: any
	items[text] = { original = text.Text, shown = text.Text }
	text.AutoLocalize = false
	text:GetPropertyChangedSignal("Text"):Connect(function()
		local item = items[text]
		if item and text.Text ~= item.shown then
			item.original = text.Text
			apply(text)
		end
	end)
	text.Destroying:Connect(function()
		items[text] = nil
	end)
	apply(text)
end

function Localize.watch(root: Instance)
	root.DescendantAdded:Connect(bind)
	for _, item in root:GetDescendants() do
		bind(item)
	end
end

function Localize.toggle()
	Localize.language = if Localize.language == "pt" then "en" else "pt"
	for label in items do
		apply(label)
	end
end

return Localize

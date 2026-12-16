--!strict
-- Progresso salvo com DataStore. Sem publicação ou sem acesso à API, fica só na memória.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Config = require(shared_:WaitForChild("Config"))
local Shop = require(shared_:WaitForChild("Shop"))

local ok, store = pcall(function()
	return DataStoreService:GetDataStore("CataclismoPerfil")
end)
if not ok then
	print("[cataclismo] sem DataStore: progresso só nesta sessão")
end

local profiles: { [Player]: Shop.Profile } = {}
local dirty: { [Player]: boolean } = {}
local canSave: { [Player]: boolean } = {}

local Profiles = {}

function Profiles.get(player: Player): Shop.Profile?
	return profiles[player]
end

-- o dinheiro replica sozinho por atributo
function Profiles.changed(player: Player)
	local profile = profiles[player]
	if profile then
		dirty[player] = true
		player:SetAttribute("Dinheiro", profile.money)
	end
end

local function save(player: Player)
	local profile = profiles[player]
	if not ok or not profile or not canSave[player] or not dirty[player] then
		return
	end
	dirty[player] = nil
	local saved, problem = pcall(function()
		store:SetAsync(tostring(player.UserId), profile)
	end)
	if not saved then
		dirty[player] = true
		warn(`[cataclismo] não salvou o progresso: {problem}`)
	end
end

local function load(player: Player)
	local data = nil
	-- se a leitura falhar, não grava por cima do que existe
	local loaded = ok
		and pcall(function()
			data = store:GetAsync(tostring(player.UserId))
		end)
	canSave[player] = loaded
	profiles[player] = Shop.sanitize(data)
	if Config.TestArsenal then
		canSave[player] = false
		local profile = profiles[player]
		profile.money = 1000000
		for _, item in Shop.Weapons do
			if not Shop.owns(profile, item.id) then
				table.insert(profile.weapons, item.id)
			end
		end
	end
	player:SetAttribute("Dinheiro", profiles[player].money)
end

function Profiles.start(onLoaded: (player: Player) -> ())
	local function join(player: Player)
		load(player)
		onLoaded(player)
	end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player], dirty[player], canSave[player] = nil, nil, nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			save(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				save(player)
			end
		end
	end)
end

return Profiles

--!strict
-- Perfil da sessão: dinheiro, armas e upgrades valem só enquanto se joga.
-- Recordes e skins serão salvos quando chegarem (B-013 e B-014).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage:WaitForChild("CataShared"):WaitForChild("Shop"))

local profiles: { [Player]: Shop.Profile } = {}

local Profiles = {}

function Profiles.get(player: Player): Shop.Profile?
	return profiles[player]
end

-- o dinheiro replica sozinho por atributo
function Profiles.changed(player: Player)
	local profile = profiles[player]
	if profile then
		player:SetAttribute("Dinheiro", profile.money)
	end
end

function Profiles.set(player: Player, profile: Shop.Profile)
	profiles[player] = profile
	Profiles.changed(player)
end

function Profiles.start(onLoaded: (player: Player) -> ())
	local function join(player: Player)
		Profiles.set(player, Shop.newProfile())
		onLoaded(player)
	end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		profiles[player] = nil
	end)
end

return Profiles

--!strict
-- Números do B-001. Distâncias em studs, tempos em segundos.
return {
	Meteor = {
		Cooldown = 3,
		Warning = 1.6,
		CraterRadius = 36,
		CraterDepth = 16,
		BlastRadius = 70, -- alcance que solta peças
		VaporizeRadius = 20, -- aqui a peça some sem virar destroço
		CharRadius = 52,
		Impulse = 95, -- velocidade inicial do destroço no centro
		SkyOffset = { x = -140, y = 230, z = 90 },
	},
	Slash = {
		Cooldown = 0.35,
		ChargedCooldown = 3,
		HoldToCharge = 0.7,
		ComboWindow = 1,
		Start = 6, -- o corte começa à frente do jogador
		Height = 45, -- altura da lâmina sobre as construções
		Quick = { Length = 60, Width = 6, Depth = 8, Impulse = 70 },
		Charged = { Length = 140, Width = 10, Depth = 16, Impulse = 120 },
	},
	Bolt = {
		Cooldown = 1.5,
		Warning = 0.35,
		CraterRadius = 10,
		CraterDepth = 5,
		BlastRadius = 18,
		ChainRadius = 70,
		ChainCount = 3,
		ChainBlast = 9,
		Cracks = 5,
		CrackSteps = 4,
		CrackStep = 8,
		CrackWidth = 5,
		CrackDepth = 5,
		Impulse = 60,
	},
	Hurricane = {
		Cooldown = 10,
		Duration = 8,
		Speed = 28,
		Step = 0.25,
		Radius = 18, -- alcance que arranca peças
		Lift = 55,
		TrailWidth = 14,
		TrailDepth = 3,
	},
	Lance = {
		Cooldown = 9,
		Channel = 0.9,
		Duration = 2.6,
		Step = 0.2,
		Start = 6,
		Length = 420,
		Radius = 10,
		Impulse = 110,
		TurnDegrees = 70, -- giro máximo por segundo
	},
	Fireball = {
		Speed = 150,
	},
	Round = {
		Goal = 80, -- % das construções
		ThreeStars = 120, -- segundos
		TwoStars = 210,
	},
	-- simula a posse do game pass até o B-008
	PassOwned = false,
	-- só para testar: todas as armas e muito dinheiro, sem salvar
	TestArsenal = false,
	Map = {
		HalfSize = 192, -- área onde se pode mirar e que o reset restaura
		MinY = -64,
		MaxY = 160,
	},
	Debris = {
		LimitDesktop = 250,
		LimitTouch = 100,
		MaxPerEvent = 320, -- o servidor não manda mais destroços do que o cliente mostra
		Lifetime = 9,
	},
}

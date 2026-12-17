--!strict
-- Part-based buildings: the server only decides what broke and hides the part;
-- each client spawns and simulates its own debris.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Rules = require(shared_:WaitForChild("Rules"))

export type Break = { part: BasePart, velocity: Vector3, charred: boolean }

type Structure = {
	parts: { BasePart },
	adjacency: { { number } },
	alive: { boolean },
	grounded: { boolean },
	base: number, -- ground height of this building
	health: { number },
	counts: boolean, -- trees don't count toward the city's destruction percentage
	full: number, -- health when intact
	top: Vector3, -- where the health bar is shown
}

local structures: { Structure } = {}
local hurt: { [number]: boolean } = {} -- buildings hit since the last report
local total, broken = 0, 0
local dealt, taken = 0, 0 -- toughness destroyed, which is converted into money

local Structures = {}

local function halfExtents(part: BasePart): Vector3
	local cf, s = part.CFrame, part.Size / 2
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	return Vector3.new(
		math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z,
		math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z,
		math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
	)
end

local function touching(a: BasePart, b: BasePart): boolean
	local gap = a.Position - b.Position
	local reach = halfExtents(a) + halfExtents(b) + Vector3.one * 0.25
	return math.abs(gap.X) <= reach.X and math.abs(gap.Y) <= reach.Y and math.abs(gap.Z) <= reach.Z
end

-- forget the previous city before loading another one
function Structures.clear()
	table.clear(structures)
	table.clear(hurt)
	total, broken = 0, 0
	dealt, taken = 0, 0
end

function Structures.load(folder: Instance)
	local list: { Instance } = {}
	for _, child in folder:GetChildren() do
		if child:FindFirstChildOfClass("Model") then
			for _, inner in child:GetChildren() do
				table.insert(list, inner)
			end
		else
			table.insert(list, child)
		end
	end
	for _, child in list do
		local parts: { BasePart } = {}
		for _, item in child:GetDescendants() do
			if item:IsA("BasePart") then
				item:SetAttribute("Transparency0", item.Transparency)
				table.insert(parts, item)
			end
		end
		local base = math.huge
		for _, part in parts do
			base = math.min(base, part.Position.Y - halfExtents(part).Y)
		end
		local structure: Structure = {
			parts = parts,
			adjacency = {},
			alive = {},
			grounded = {},
			base = base,
			health = {},
			counts = child.Name ~= "Arvore",
			full = 0,
			top = Vector3.zero,
		}
		local sum, highest = Vector3.zero, -math.huge
		for _, part in parts do
			structure.full += Rules.resistance(part.Material.Name)
			sum += part.Position
			highest = math.max(highest, part.Position.Y + halfExtents(part).Y)
		end
		if #parts > 0 then
			structure.top = Vector3.new(sum.X / #parts, highest, sum.Z / #parts)
		end
		for index, part in parts do
			structure.adjacency[index] = {}
			structure.alive[index] = true
			structure.health[index] = Rules.resistance(part.Material.Name)
			structure.grounded[index] = part.Position.Y - halfExtents(part).Y <= base + 0.6
		end
		for i = 1, #parts do
			for j = i + 1, #parts do
				if touching(parts[i], parts[j]) then
					table.insert(structure.adjacency[i], j)
					table.insert(structure.adjacency[j], i)
				end
			end
		end
		total += if structure.counts then #parts else 0
		table.insert(structures, structure)
	end
end

local function hide(part: BasePart, hidden: boolean)
	part.Transparency = if hidden then 1 else part:GetAttribute("Transparency0") :: number
	part.CanCollide = not hidden
	part.CanQuery = not hidden
	part.CanTouch = not hidden
	part.CastShadow = not hidden
end

export type Strike = {
	-- debris velocity, or nil if the part wasn't hit
	hit: (position: Vector3, half: Vector3) -> Vector3?,
	lostGround: (position: Vector3) -> boolean,
	center: (position: Vector3) -> Vector3, -- point of the strike closest to the part
	vaporize: number,
	char: number,
	damage: number?, -- with no damage set, breaks any part
	scorch: boolean?, -- scorches whatever is left standing around it
	once: { [BasePart]: boolean }?, -- continuous strikes damage each part only once
}

function Structures.strike(strike: Strike): { Break }
	local result: { Break } = {}
	local random = Random.new()
	for order, structure in structures do
		local function release(index: number, velocity: Vector3)
			hurt[order] = true
			local part = structure.parts[index]
			structure.alive[index] = false
			broken += if structure.counts then 1 else 0
			dealt += structure.health[index]
			local distance = (part.Position - strike.center(part.Position)).Magnitude
			if distance > strike.vaporize or random:NextNumber() < 0.3 then
				table.insert(result, { part = part, velocity = velocity, charred = distance < strike.char })
			end
			hide(part, true)
		end

		local touched = false
		for index, part in structure.parts do
			if not structure.alive[index] then
				continue
			end
			if strike.lostGround(part.Position) then
				structure.grounded[index] = false -- the ground underneath is gone
				touched = true
			end
			local velocity = strike.hit(part.Position, halfExtents(part))
			if velocity and not (strike.once and strike.once[part]) then
				if strike.once then
					strike.once[part] = true
				end
				local damage = strike.damage or math.huge
				if damage < structure.health[index] then
					-- survived: crack and darken
					structure.health[index] -= damage
					hurt[order] = true
					dealt += damage
					if part:GetAttribute("Color0") == nil then
						part:SetAttribute("Color0", part.Color)
					end
					local worn = 1 - structure.health[index] / Rules.resistance(part.Material.Name)
					part.Color = (part:GetAttribute("Color0") :: Color3):Lerp(Color3.fromRGB(25, 20, 18), 0.2 + worn * 0.4)
				else
					release(index, velocity)
					touched = true
				end
			end
		end
		if not touched then
			continue
		end
		-- anything left unsupported collapses
		local supported = Rules.supported(structure.adjacency, structure.alive, structure.grounded)
		for index = 1, #structure.parts do
			if structure.alive[index] and not supported[index] then
				release(index, Vector3.new(random:NextNumber(-4, 4), -2, random:NextNumber(-4, 4)))
			end
		end
		-- burn marks on whatever is still standing
		for index, part in structure.parts do
			if
				(strike.scorch or not strike.damage)
				and structure.alive[index]
				and (part.Position - strike.center(part.Position)).Magnitude < strike.char * 1.4
			then
				if part:GetAttribute("Color0") == nil then
					part:SetAttribute("Color0", part.Color)
				end
				part.Color = (part:GetAttribute("Color0") :: Color3):Lerp(Color3.fromRGB(25, 20, 18), 0.6)
			end
		end
	end
	return result
end

-- Damaging explosion: hits anything touching the sphere, without opening the ground under the building.
function Structures.burst(center: Vector3, radius: number, damage: number, impulse: number): { Break }
	local random = Random.new()
	return Structures.strike({
		hit = function(position: Vector3, half: Vector3): Vector3?
			local offset = position - center
			local gap = Vector3.new(
				math.max(math.abs(offset.X) - half.X, 0),
				math.max(math.abs(offset.Y) - half.Y, 0),
				math.max(math.abs(offset.Z) - half.Z, 0)
			)
			if gap.Magnitude >= radius then
				return nil
			end
			local direction = (offset + Vector3.new(0, radius * 0.6, 0)).Unit
			return direction * impulse * random:NextNumber(0.7, 1.2)
		end,
		lostGround = function()
			return false
		end,
		center = function()
			return center
		end,
		vaporize = -1,
		char = radius,
		damage = damage,
	})
end

function Structures.blast(
	center: Vector3,
	blast: number,
	vaporize: number,
	crater: number,
	charRadius: number,
	impulse: number,
	damage: number?
): { Break }
	local random = Random.new()
	return Structures.strike({
		hit = function(position: Vector3): Vector3?
			local offset = position - center
			if offset.Magnitude >= blast then
				return nil
			end
			local strength = 1 - offset.Magnitude / blast
			local direction = (Vector3.new(offset.X, 0, offset.Z) + Vector3.new(0, blast * 0.35, 0)).Unit
			return direction * impulse * (0.35 + strength) * random:NextNumber(0.8, 1.2)
		end,
		lostGround = function(position: Vector3): boolean
			return crater > 0 and Vector2.new(position.X - center.X, position.Z - center.Z).Magnitude < crater + 2
		end,
		center = function()
			return center
		end,
		vaporize = vaporize,
		char = charRadius,
		damage = damage,
		scorch = true,
	})
end

-- Vertical blade from a to b: splits whatever crosses the line and pushes it to the sides.
function Structures.slash(
	a: Vector3,
	b: Vector3,
	width: number,
	height: number,
	impulse: number,
	damage: number?
): { Break }
	local random = Random.new()
	local along = (b - a).Unit
	local side = Vector3.new(-along.Z, 0, along.X)
	local function distance(position: Vector3): number
		return Rules.segmentDistance(position.X, position.Z, a.X, a.Z, b.X, b.Z)
	end
	return Structures.strike({
		hit = function(position: Vector3, half: Vector3): Vector3?
			local reach = width / 2 + math.abs(side.X) * half.X + math.abs(side.Z) * half.Z
			if distance(position) >= reach or position.Y > math.max(a.Y, b.Y) + height then
				return nil
			end
			local away = if (position - a):Dot(side) >= 0 then side else -side
			return (away * 0.7 + along * 0.4 + Vector3.new(0, 0.5, 0)) * impulse * random:NextNumber(0.7, 1.2)
		end,
		lostGround = function(position: Vector3): boolean
			return distance(position) < width / 2 + 1
		end,
		center = function(position: Vector3): Vector3
			local t = math.clamp((position - a):Dot(along), 0, (b - a).Magnitude)
			return a + along * t
		end,
		vaporize = width / 4,
		char = width,
		damage = damage,
	})
end

-- Highest standing parts near the point, for lightning to chain between.
function Structures.highest(center: Vector3, radius: number, count: number, spacing: number): { Vector3 }
	local candidates: { Vector3 } = {}
	for _, structure in structures do
		for index, part in structure.parts do
			local offset = part.Position - center
			if structure.alive[index] and Vector2.new(offset.X, offset.Z).Magnitude < radius then
				table.insert(candidates, part.Position)
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.Y > b.Y
	end)
	local chosen: { Vector3 } = {}
	for _, position in candidates do
		local apart = (position - center).Magnitude >= spacing
		for _, other in chosen do
			apart = apart and (position - other).Magnitude >= spacing
		end
		if apart then
			table.insert(chosen, position)
			if #chosen == count then
				break
			end
		end
	end
	return chosen
end

-- Hurricane: gradually rips out whatever is inside the radius, favoring the higher parts.
function Structures.vortex(center: Vector3, radius: number, lift: number, damage: number?): { Break }
	local random = Random.new()
	return Structures.strike({
		hit = function(position: Vector3): Vector3?
			local offset = Vector3.new(position.X - center.X, 0, position.Z - center.Z)
			if offset.Magnitude >= radius then
				return nil
			end
			local chance = 0.06 + math.clamp((position.Y - center.Y) / 90, 0, 0.25)
			if random:NextNumber() > chance then
				return nil
			end
			local out = if offset.Magnitude > 0.1 then offset.Unit else Vector3.new(1, 0, 0)
			local swirl = Vector3.new(-out.Z, 0, out.X)
			return swirl * 45 - out * 10 + Vector3.new(0, lift * random:NextNumber(0.7, 1.3), 0)
		end,
		lostGround = function()
			return false
		end,
		center = function(position: Vector3): Vector3
			return position
		end,
		vaporize = -1, -- everything becomes debris
		char = 0,
		damage = damage,
	})
end

-- Horizontal beam from a to b.
function Structures.beam(
	a: Vector3,
	b: Vector3,
	radius: number,
	impulse: number,
	damage: number?,
	once: { [BasePart]: boolean }?
): { Break }
	local random = Random.new()
	local along = (b - a).Unit
	local side = Vector3.new(-along.Z, 0, along.X)
	local function distance(position: Vector3): number
		return Rules.segmentDistance(position.X, position.Z, a.X, a.Z, b.X, b.Z)
	end
	return Structures.strike({
		hit = function(position: Vector3, half: Vector3): Vector3?
			local reach = radius + math.abs(side.X) * half.X + math.abs(side.Z) * half.Z
			if distance(position) >= reach or math.abs(position.Y - a.Y) >= radius + half.Y then
				return nil
			end
			local away = if (position - a):Dot(side) >= 0 then side else -side
			return (along * 0.9 + away * 0.35 + Vector3.new(0, 0.3, 0)) * impulse * random:NextNumber(0.8, 1.2)
		end,
		lostGround = function(position: Vector3): boolean
			return distance(position) < radius
		end,
		center = function(position: Vector3): Vector3
			local t = math.clamp((position - a):Dot(along), 0, (b - a).Magnitude)
			return a + along * t
		end,
		vaporize = radius * 0.6,
		char = radius * 1.6,
		damage = damage,
		once = once,
	})
end

function Structures.reset()
	table.clear(hurt)
	for _, structure in structures do
		for index, part in structure.parts do
			structure.alive[index] = true
			structure.health[index] = Rules.resistance(part.Material.Name)
			structure.grounded[index] = part.Position.Y - halfExtents(part).Y <= structure.base + 0.6
			hide(part, false)
			local original = part:GetAttribute("Color0")
			if original then
				part.Color = original :: Color3
				part:SetAttribute("Color0", nil)
			end
		end
	end
	broken = 0
	dealt, taken = 0, 0
end

-- parts that are unsupported before any strike (a map authoring error)
function Structures.floating(): { BasePart }
	local result: { BasePart } = {}
	for _, structure in structures do
		local supported = Rules.supported(structure.adjacency, structure.alive, structure.grounded)
		for index, part in structure.parts do
			if structure.alive[index] and not supported[index] then
				table.insert(result, part)
			end
		end
	end
	return result
end

function Structures.dealt(): number
	return dealt
end

export type Life = { id: number, fraction: number, position: Vector3 }

-- remaining health of each building hit since the last call
function Structures.damaged(): { Life }
	local result: { Life } = {}
	for order in hurt do
		local structure = structures[order]
		if structure.counts and structure.full > 0 then
			local left = 0
			for index, health in structure.health do
				if structure.alive[index] then
					left += health
				end
			end
			table.insert(result, { id = order, fraction = left / structure.full, position = structure.top })
		end
	end
	table.clear(hurt)
	return result
end

-- what was destroyed since the last collection; call right after a strike
function Structures.take(): number
	local fresh = dealt - taken
	taken = dealt
	return fresh
end

function Structures.percent(): number
	return if total == 0 then 0 else math.floor(broken / total * 100)
end

return Structures

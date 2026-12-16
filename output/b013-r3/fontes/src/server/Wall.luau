--!strict
-- O muro do ranking: fica na lateral da cidade, fora da área de tiro, e nada o derruba.
local Wall = {}

local parts: { [string]: Part } = {}

local function slab(name: string): Part
	local part = parts[name]
	if not part then
		part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Material = Enum.Material.Slate
		part.Color = Color3.fromRGB(30, 26, 40)
		part.TopSurface = Enum.SurfaceType.Smooth
		part.Parent = workspace
		parts[name] = part
	end
	return part
end

-- o painel fica todo acima do chão; a base tapa o que uma cratera abrir embaixo
function Wall.fit(half: number, floor: number)
	local width = half * 1.2
	local height = width * 0.54
	for name, span in { MuroRanking = { 1, height + 1 }, MuroBase = { floor, 1 } } do
		local part = slab(name)
		part.Size = Vector3.new(width, span[2] - span[1], 8)
		-- a face da frente olha para a cidade
		local center = Vector3.new(half + 8, (span[1] + span[2]) / 2, 0)
		part.CFrame = CFrame.lookAt(center, center - Vector3.xAxis)
	end
end

return Wall

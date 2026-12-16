--!strict
-- Os tempos escritos no muro. Só mostra o que o servidor manda.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared_ = ReplicatedStorage:WaitForChild("CataShared")
local Ranking = require(shared_:WaitForChild("Ranking"))
local Lang = require(shared_:WaitForChild("Lang"))
local Sigil = require(script.Parent:WaitForChild("Sigil"))
local event = ReplicatedStorage:WaitForChild("CataEvent") :: RemoteEvent

local WallUi = {}

local WIDTH, HEIGHT = 1200, 660
local screen: SurfaceGui? = nil

local function label(parent: GuiObject, x: number, y: number, w: number, h: number, content: string, color: Color3?): TextLabel
	local text = Instance.new("TextLabel")
	text.Position = UDim2.fromOffset(x, y)
	text.Size = UDim2.fromOffset(w, h)
	text.BackgroundTransparency = 1
	text.TextColor3 = color or Color3.fromRGB(246, 236, 220)
	text.Font = Enum.Font.GothamBold
	text.TextSize = h * 0.72
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.Text = content
	text.Parent = parent
	return text
end

local function column(parent: GuiObject, x: number, heading: string, rows: { any }, best: number?, place: string?)
	label(parent, x, 130, 540, 44, heading, Color3.fromRGB(255, 160, 70))
	if #rows == 0 then
		label(parent, x, 196, 540, 34, "{wall.empty}", Color3.fromRGB(160, 150, 170))
	end
	for index, row in rows do
		local y = 184 + (index - 1) * 38
		-- título e cor vêm do passe de apoiador
		local name = if row.title then `{row.title} {row.name}` else row.name
		label(parent, x, y, 60, 34, Lang.key("wall.place", index))
		label(parent, x + 66, y, 320, 34, name, row.color)
		label(parent, x + 400, y, 140, 34, Ranking.format(row.ms))
	end
	local blue = Color3.fromRGB(150, 220, 255)
	label(parent, x, 570, 540, 36, Lang.key("wall.position", place or "—"), blue)
	label(parent, x, 610, 540, 36, Lang.key("wall.best", if best then Ranking.format(best) else "—"), blue)
end

local function draw(board: any)
	local wall = workspace:WaitForChild("MuroRanking", 10) :: BasePart?
	if not wall then
		return
	end
	local gui = screen
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Ranking"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(WIDTH, HEIGHT)
		gui.LightInfluence = 0
		gui.MaxDistance = 3000
		gui.ResetOnSpawn = false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		screen = gui
	end
	gui.Adornee = wall
	gui:ClearAllChildren()
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = Color3.fromRGB(14, 12, 16)
	panel.BorderSizePixel = 0
	panel.Parent = gui
	local title = label(panel, 0, 28, WIDTH, 68, board.title, Color3.fromRGB(255, 200, 90))
	title.TextXAlignment = Enum.TextXAlignment.Center
	if board.weapon then
		Sigil.icon(panel, board.weapon, UDim2.fromOffset(120, 62), 84)
		Sigil.icon(panel, board.weapon, UDim2.fromOffset(WIDTH - 120, 62), 84)
	end
	if board.single then
		column(panel, 330, board.phaseName, board.phase, board.myPhase, board.phasePosition)
	else
		column(panel, 40, board.phaseName, board.phase, board.myPhase, board.phasePosition)
		column(panel, 630, "{wall.fullRun}", board.run, board.myRun, board.runPosition)
	end
end

event.OnClientEvent:Connect(function(kind: string, board: any)
	if kind == "board" then
		draw(board)
	end
end)

return WallUi

-- Lobby: terrain water, spawn, player join/leave, leaderstats, the Strength sign over every head,
-- the four leaderboards (in-server ranking) and a fall guard.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local CourseData = require(Shared.Generated.CourseData)

local DataService = require(script.Parent.DataService)
local Sync = require(script.Parent.Sync)
local SanctuaryService = require(script.Parent.SanctuaryService)
local LaunchService = require(script.Parent.LaunchService)
local TrainingService = require(script.Parent.TrainingService)
local ProgressService = require(script.Parent.ProgressService)
local TrailService = require(script.Parent.TrailService)

local LobbyService = {}

local function markers(): Folder
	return workspace:WaitForChild("World"):WaitForChild("Markers") :: Folder
end

local function marker(name: string): BasePart?
	return markers():FindFirstChild(name) :: BasePart?
end

-- ---------------------------------------------------------------- water (Lune cannot write terrain voxels)
local function fillWater()
	local terrain = workspace.Terrain
	-- the sea all around, in tiles so no single call is huge
	local y = CourseData.seaLevel
	for x = -1600, 1200, 400 do
		for z = -2000, 1200, 400 do
			terrain:FillBlock(CFrame.new(x + 200, y - 4, z + 200), Vector3.new(400, 8, 400), Enum.Material.Water)
		end
	end
	for _, w in CourseData.water do
		terrain:FillBlock(CFrame.new(w[1], w[2], w[3]), Vector3.new(w[4], w[5], w[6]), Enum.Material.Water)
	end
end

-- ---------------------------------------------------------------- characters
local function standCFrame(player: Player): CFrame?
	local pad = player:GetAttribute("Pad") or 1
	local stand = marker("PadStand" .. math.max(1, pad))
	return stand and stand.CFrame * CFrame.new(0, 1, 0)
end

function LobbyService.placeAtPad(player: Player)
	local char = player.Character
	local cf = standCFrame(player)
	if char and cf then
		char:PivotTo(cf)
	end
end

local function overhead(player: Player, char: Model)
	local head = char:WaitForChild("Head", 10) :: BasePart?
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "StrengthTag"
	gui.Size = UDim2.fromOffset(200, 60)
	gui.StudsOffset = Vector3.new(0, 3.1, 0)
	gui.MaxDistance = 90
	gui.AlwaysOnTop = false
	-- the title (cosmetic) above the strength; each client writes it in its own language
	local title = Instance.new("TextLabel")
	title.Name = "TitleLabel"
	title.Size = UDim2.fromScale(1, 0.4)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = ""
	title.TextColor3 = Color3.fromRGB(120, 240, 255)
	title.TextStrokeTransparency = 0
	title.TextStrokeColor3 = Color3.fromRGB(20, 20, 40)
	title.Parent = gui
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 0.6)
	t.Position = UDim2.fromScale(0, 0.4)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 214, 90)
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(30, 20, 50)
	t.Parent = gui
	gui.Parent = head
	local function refresh()
		local s = player:GetAttribute("Strength") or 0
		t.Text = LobbyService.short(s)
	end
	refresh()
	player:GetAttributeChangedSignal("Strength"):Connect(refresh)
end

function LobbyService.short(n: number): string
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in units do
		if n >= u[1] then
			local v = n / u[1]
			return (if v >= 100 then string.format("%d", v) else string.format("%.1f", v):gsub("%.0$", "")) .. u[2]
		end
	end
	return tostring(math.floor(n))
end

local function onPlayerAdded(player: Player)
	SanctuaryService.assignPlot(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local s = Instance.new("NumberValue")
	s.Name = "Strength"
	s.Parent = ls
	local e = Instance.new("NumberValue")
	e.Name = "Ether"
	e.Parent = ls
	ls.Parent = player
	local d = DataService.load(player)
	ProgressService.ensure(d, player)
	ProgressService.attributes(player, d)
	SanctuaryService.onJoin(player, d)
	TrailService.onJoin(player, d)
	player.CharacterAdded:Connect(function(char)
		task.wait(0.2)
		LobbyService.placeAtPad(player)
		task.spawn(overhead, player, char)
		local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			hum.Died:Connect(function()
				TrainingService.stop(player)
			end)
		end
	end)
	if player.Character then
		LobbyService.placeAtPad(player)
		task.spawn(overhead, player, player.Character)
	end
	Sync.push(player)
end

local function onPlayerRemoving(player: Player)
	SanctuaryService.releasePlot(player)
	LaunchService.cancel(player)
	Sync.devForce[player] = nil
	DataService.release(player)
end

-- ---------------------------------------------------------------- leaderboards (this server)
local BOARDS = {
	{ marker = "BoardStrength", attr = "Strength" },
	{ marker = "BoardDistance", attr = "BestDistance", suffix = " m" },
	{ marker = "BoardMarksman", attr = "BullseyeBest", suffix = "x" },
	{ marker = "BoardIncome", attr = "PerSec", suffix = "/s" },
}

local function boardGui(name: string): SurfaceGui?
	local panel = workspace.World:FindFirstChild(name .. "Panel", true)
	return panel and panel:FindFirstChild("Board") :: SurfaceGui?
end

local function buildBoard(gui: SurfaceGui)
	local list = Instance.new("Frame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.Size = UDim2.new(1, -40, 1, -150)
	list.Position = UDim2.fromOffset(20, 130)
	list.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	for i = 1, 8 do
		local row = Instance.new("TextLabel")
		row.Name = "Row" .. i
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, 56)
		row.BackgroundColor3 = if i == 1 then Color3.fromRGB(255, 196, 40) elseif i == 2 then Color3.fromRGB(200, 205, 214) elseif i == 3 then Color3.fromRGB(205, 127, 50) else Color3.fromRGB(50, 44, 80)
		row.BackgroundTransparency = if i <= 3 then 0.15 else 0.3
		row.Font = Enum.Font.FredokaOne
		row.TextScaled = true
		row.TextColor3 = Color3.new(1, 1, 1)
		row.TextStrokeTransparency = 0
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = ""
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 12)
		c.Parent = row
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.Parent = row
		row.Parent = list
	end
end

local function updateBoards()
	local players = Players:GetPlayers()
	for _, b in BOARDS do
		local gui = boardGui(b.marker)
		if gui then
			if not gui:FindFirstChild("Rows") then
				buildBoard(gui)
			end
			table.sort(players, function(x, y)
				return (x:GetAttribute(b.attr) or 0) > (y:GetAttribute(b.attr) or 0)
			end)
			for i = 1, 8 do
				local row = gui.Rows:FindFirstChild("Row" .. i) :: TextLabel
				local p = players[i]
				if p then
					row.Text = ("#%d  %s   %s%s"):format(i, p.DisplayName, LobbyService.short(p:GetAttribute(b.attr) or 0), b.suffix or "")
				else
					row.Text = ("#%d  ---"):format(i)
				end
			end
		end
	end
end

function LobbyService.start()
	task.spawn(fillWater)
	local spawnMarker = marker("Spawn")
	local sp = Instance.new("SpawnLocation")
	sp.Name = "LobbySpawn"
	sp.Anchored = true
	sp.Size = Vector3.new(10, 1, 10)
	sp.CFrame = if spawnMarker then spawnMarker.CFrame * CFrame.new(0, -0.4, 0) else CFrame.new(0, 24, 244)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Duration = 0
	sp.Parent = workspace
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end
	task.spawn(function()
		while true do
			updateBoards()
			-- fall guard: anyone in the sea or under the map goes back to their pad
			for _, p in Players:GetPlayers() do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and not root.Anchored and (root.Position.Y < Config.Launch.fallGuardY or root.Position.Z < -40) then
					LobbyService.placeAtPad(p)
				end
			end
			task.wait(3)
		end
	end)
end

return LobbyService

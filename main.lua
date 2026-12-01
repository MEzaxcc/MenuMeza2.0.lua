local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("MezaMenu2Gui")
if oldGui then
	oldGui:Destroy()
end

-- ==========================================
-- 1. НАСТРОЙКИ ТЕМЫ И РЕПОЗИТОРИЯ
-- ==========================================
local CONFIG = {
	Title = "Meza Menu (2.0)",
	RepoBase = "https://raw.githubusercontent.com/MEzaxcc/MenuMeza2.0.lua/refs/heads/main",
	ToggleKey = Enum.KeyCode.RightShift,
}

local THEME = {
	Window = Color3.fromRGB(20, 18, 25),
	Header = Color3.fromRGB(24, 21, 30),
	Panel = Color3.fromRGB(27, 24, 34),
	Input = Color3.fromRGB(36, 32, 46),
	Button = Color3.fromRGB(38, 34, 49),
	Border = Color3.fromRGB(54, 49, 68),
	Active = Color3.fromRGB(112, 106, 132),
	Text = Color3.fromRGB(225, 222, 235),
	Muted = Color3.fromRGB(130, 125, 148),
}

-- Кэш загруженных модулей функций на текущую сессию
local LoadedFeatures = {}
local SharedContext = {
	Theme = THEME,
	Values = {}, -- сюда сохраняются текущие значения всех контролов (галочки, слайдеры, поля)
}

-- Подтягивает файл функции с GitHub при обращении к элементу меню
local function invokeRemoteFeature(relPath, payload)
	if not relPath or relPath == "" then
		return
	end

	local moduleFn = LoadedFeatures[relPath]
	if moduleFn == nil then
		local url = CONFIG.RepoBase .. "/" .. string.gsub(relPath, "^/+", "") .. "?t=" .. tostring(os.clock())
		local okHttp, source = pcall(function()
			return game:HttpGet(url)
		end)

		if not okHttp or type(source) ~= "string" or #source == 0 then
			warn("[MezaMenu] Не удалось скачать функцию с GitHub:", relPath, "|", tostring(source))
			LoadedFeatures[relPath] = false
			return
		end

		if string.sub(source, 1, 1) == "<" or string.find(source, "404: Not Found", 1, true) then
			warn("[MezaMenu] Файл функции не найден на GitHub (404):", relPath)
			LoadedFeatures[relPath] = false
			return
		end

		local chunk, compileErr = loadstring(source)
		if not chunk then
			warn("[MezaMenu] Ошибка синтаксиса в файле функции:", relPath, "|", tostring(compileErr))
			LoadedFeatures[relPath] = false
			return
		end

		local okInit, result = pcall(chunk, SharedContext)
		if not okInit then
			warn("[MezaMenu] Ошибка инициализации функции:", relPath, "|", tostring(result))
			LoadedFeatures[relPath] = false
			return
		end

		if type(result) == "function" then
			moduleFn = result
		elseif type(result) == "table" and type(result.Run) == "function" then
			moduleFn = result.Run
		else
			moduleFn = function() end
		end

		LoadedFeatures[relPath] = moduleFn
	end

	if type(moduleFn) == "function" then
		local okExec, execErr = pcall(moduleFn, payload, SharedContext)
		if not okExec then
			warn("[MezaMenu] Ошибка выполнения функции:", relPath, "|", tostring(execErr))
		end
	end
end

-- ==========================================
-- 2. ПОСТРОЕНИЕ ОКНА И ЭЛЕМЕНТОВ МЕНЮ
-- ==========================================
local function stroke(inst, col)
	local s = Instance.new("UIStroke")
	s.Color = col or THEME.Border
	s.Thickness = 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function corner(inst, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px or 3)
	c.Parent = inst
	return c
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MezaMenu2Gui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.fromOffset(520, 540)
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = THEME.Window
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui
stroke(mainFrame)
corner(mainFrame, 4)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 34)
topBar.BackgroundColor3 = THEME.Header
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame
corner(topBar, 4)

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -44, 1, 0)
titleLabel.Position = UDim2.fromOffset(12, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = CONFIG.Title
titleLabel.TextColor3 = THEME.Text
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
titleLabel.Font = Enum.Font.Code
titleLabel.TextSize = 14
titleLabel.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.Position = UDim2.new(1, -31, 0, 3)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = THEME.Muted
closeBtn.Font = Enum.Font.Code
closeBtn.TextSize = 14
closeBtn.Parent = topBar

closeBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
end)

local dragging, dragStart, startPos = false, nil, nil
topBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and input.Position.X < closeBtn.AbsolutePosition.X then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position
	end
end)
topBar.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = false
	end
end)

local activeSliderFn = nil
UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		if dragging and startPos then
			local d = input.Position - dragStart
			mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		elseif activeSliderFn then
			activeSliderFn(input.Position.X)
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		activeSliderFn = nil
	end
end)

local tabBar = Instance.new("ScrollingFrame")
tabBar.Size = UDim2.new(1, -24, 0, 32)
tabBar.Position = UDim2.fromOffset(12, 42)
tabBar.BackgroundTransparency = 1
tabBar.ScrollBarThickness = 2
tabBar.ScrollingDirection = Enum.ScrollingDirection.X
tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
tabBar.BorderSizePixel = 0
tabBar.Parent = mainFrame

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 12)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabBar

local tabLine = Instance.new("Frame")
tabLine.Size = UDim2.new(1, -24, 0, 1)
tabLine.Position = UDim2.fromOffset(12, 75)
tabLine.BackgroundColor3 = THEME.Border
tabLine.BorderSizePixel = 0
tabLine.Parent = mainFrame

local panel = Instance.new("ScrollingFrame")
panel.Size = UDim2.new(1, -24, 1, -88)
panel.Position = UDim2.fromOffset(12, 82)
panel.BackgroundColor3 = THEME.Panel
panel.BorderSizePixel = 0
panel.ScrollBarThickness = 3
panel.ScrollBarImageColor3 = THEME.Active
panel.CanvasSize = UDim2.new(0, 0, 0, 0)
panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
panel.Parent = mainFrame
stroke(panel)
corner(panel, 4)

local panelPad = Instance.new("UIPadding")
panelPad.PaddingTop = UDim.new(0, 12)
panelPad.PaddingBottom = UDim.new(0, 12)
panelPad.PaddingLeft = UDim.new(0, 14)
panelPad.PaddingRight = UDim.new(0, 14)
panelPad.Parent = panel

local panelList = Instance.new("UIListLayout")
panelList.Padding = UDim.new(0, 10)
panelList.SortOrder = Enum.SortOrder.LayoutOrder
panelList.Parent = panel

local pages = {}
local tabsByName = {}
local activeTabBtn, activeTabUnderline, activePage
local accentTargets = {}

local function registerAccent(inst, prop)
	table.insert(accentTargets, { inst = inst, prop = prop or "BackgroundColor3" })
end

local function setAccentColor(color3)
	if typeof(color3) ~= "Color3" then return end
	THEME.Active = color3
	panel.ScrollBarImageColor3 = color3
	for _, entry in ipairs(accentTargets) do
		if entry.inst and entry.inst.Parent then
			entry.inst[entry.prop] = color3
		end
	end
end

SharedContext.SetAccentColor = setAccentColor
SharedContext.SetToggleKey = function(keyCode)
	if typeof(keyCode) == "EnumItem" and keyCode.EnumType == Enum.KeyCode then
		CONFIG.ToggleKey = keyCode
	end
end

local function addTab(name)
	local key = string.lower(tostring(name))
	if tabsByName[key] then
		return tabsByName[key]
	end

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(0, 28)
	btn.AutomaticSize = Enum.AutomaticSize.X
	btn.BackgroundTransparency = 1
	btn.Text = key
	btn.TextColor3 = THEME.Muted
	btn.Font = Enum.Font.Code
	btn.TextSize = 13
	btn.Parent = tabBar

	local underline = Instance.new("Frame")
	underline.Size = UDim2.new(1, 0, 0, 2)
	underline.Position = UDim2.new(0, 0, 1, -2)
	underline.BackgroundColor3 = THEME.Active
	underline.BorderSizePixel = 0
	underline.Visible = false
	underline.Parent = btn
	registerAccent(underline, "BackgroundColor3")

	local page = Instance.new("Frame")
	page.Size = UDim2.new(1, 0, 0, 0)
	page.AutomaticSize = Enum.AutomaticSize.Y
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	table.insert(pages, page)
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local function selectThis()
		if activeTabBtn then activeTabBtn.TextColor3 = THEME.Muted end
		if activeTabUnderline then activeTabUnderline.Visible = false end
		if activePage then activePage.Visible = false end

		btn.TextColor3 = THEME.Text
		underline.Visible = true
		page.Visible = true

		activeTabBtn = btn
		activeTabUnderline = underline
		activePage = page
	end

	btn.MouseButton1Click:Connect(selectThis)
	if #pages == 1 then
		selectThis()
	end

	local api = {}

	function api:AddLabel(text)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 18)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = THEME.Muted
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Font = Enum.Font.Code
		lbl.TextSize = 12
		lbl.LayoutOrder = nextOrder()
		lbl.Parent = page
		return lbl
	end

	-- Чекбокс-сетка: при клике тянет и запускает githubPath из репозитория
	function api:AddCheckboxGrid(rowsData)
		local grid = Instance.new("Frame")
		grid.Size = UDim2.new(1, 0, 0, #rowsData * 26)
		grid.BackgroundTransparency = 1
		grid.LayoutOrder = nextOrder()
		grid.Parent = page

		for rIdx, pair in ipairs(rowsData) do
			local y = (rIdx - 1) * 26
			for cIdx = 1, 2 do
				local item = pair[cIdx]
				if item then
					local xScale = (cIdx == 1) and 0 or 0.5
					local xOffset = (cIdx == 1) and 0 or 8

					local rowBtn = Instance.new("TextButton")
					rowBtn.Size = UDim2.new(0.5, -8, 0, 22)
					rowBtn.Position = UDim2.new(xScale, xOffset, 0, y)
					rowBtn.BackgroundTransparency = 1
					rowBtn.Text = ""
					rowBtn.Parent = grid

					local state = item.default == true
					local stateKey = item.id or item.label
					SharedContext.Values[stateKey] = state

					local box = Instance.new("TextLabel")
					box.Size = UDim2.fromOffset(18, 18)
					box.Position = UDim2.new(0, 0, 0.5, -9)
					box.BackgroundColor3 = state and THEME.Active or THEME.Input
					box.BorderSizePixel = 0
					box.Text = state and "✓" or ""
					box.TextColor3 = THEME.Text
					box.Font = Enum.Font.GothamBold
					box.TextSize = 12
					box.Parent = rowBtn
					stroke(box)
					corner(box, 3)

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.new(1, -26, 1, 0)
					lbl.Position = UDim2.fromOffset(26, 0)
					lbl.BackgroundTransparency = 1
					lbl.Text = item.label
					lbl.TextColor3 = state and THEME.Text or THEME.Muted
					lbl.TextXAlignment = Enum.TextXAlignment.Left
					lbl.TextTruncate = Enum.TextTruncate.AtEnd
					lbl.Font = Enum.Font.Code
					lbl.TextSize = 12
					lbl.Parent = rowBtn

					rowBtn.MouseButton1Click:Connect(function()
						state = not state
						SharedContext.Values[stateKey] = state
						box.BackgroundColor3 = state and THEME.Active or THEME.Input
						box.Text = state and "✓" or ""
						lbl.TextColor3 = state and THEME.Text or THEME.Muted

						if item.githubPath then
							invokeRemoteFeature(item.githubPath, {
								enabled = state,
								id = stateKey,
								label = item.label,
							})
						end
					end)
				end
			end
		end
	end

	-- Поле ввода числа с "-" и "+": при изменении тянет githubPath с GitHub
	function api:AddNumberStepInput(labelText, defaultVal, minVal, maxVal, stepVal, githubPath, id)
		local wrap = Instance.new("Frame")
		wrap.Size = UDim2.new(1, 0, 0, 56)
		wrap.BackgroundTransparency = 1
		wrap.LayoutOrder = nextOrder()
		wrap.Parent = page

		local topLbl = Instance.new("TextLabel")
		topLbl.Size = UDim2.new(1, 0, 0, 18)
		topLbl.BackgroundTransparency = 1
		topLbl.Text = labelText
		topLbl.TextColor3 = THEME.Muted
		topLbl.TextXAlignment = Enum.TextXAlignment.Left
		topLbl.Font = Enum.Font.Code
		topLbl.TextSize = 12
		topLbl.Parent = wrap

		local cur = defaultVal or 0
		local step = stepVal or 1
		local stateKey = id or labelText
		SharedContext.Values[stateKey] = cur

		local box = Instance.new("TextBox")
		box.Size = UDim2.new(1, -66, 0, 30)
		box.Position = UDim2.fromOffset(0, 22)
		box.BackgroundColor3 = THEME.Input
		box.Text = tostring(cur)
		box.TextColor3 = THEME.Text
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.ClearTextOnFocus = false
		box.Font = Enum.Font.Code
		box.TextSize = 13
		box.Parent = wrap
		stroke(box)
		corner(box, 3)

		local boxPad = Instance.new("UIPadding")
		boxPad.PaddingLeft = UDim.new(0, 8)
		boxPad.PaddingRight = UDim.new(0, 8)
		boxPad.Parent = box

		local minusBtn = Instance.new("TextButton")
		minusBtn.Size = UDim2.fromOffset(28, 30)
		minusBtn.Position = UDim2.new(1, -60, 0, 22)
		minusBtn.BackgroundColor3 = THEME.Button
		minusBtn.Text = "-"
		minusBtn.TextColor3 = THEME.Text
		minusBtn.Font = Enum.Font.Code
		minusBtn.TextSize = 14
		minusBtn.Parent = wrap
		stroke(minusBtn)
		corner(minusBtn, 3)

		local plusBtn = Instance.new("TextButton")
		plusBtn.Size = UDim2.fromOffset(28, 30)
		plusBtn.Position = UDim2.new(1, -28, 0, 22)
		plusBtn.BackgroundColor3 = THEME.Button
		plusBtn.Text = "+"
		plusBtn.TextColor3 = THEME.Text
		plusBtn.Font = Enum.Font.Code
		plusBtn.TextSize = 14
		plusBtn.Parent = wrap
		stroke(plusBtn)
		corner(plusBtn, 3)

		local function setValue(v)
			local num = tonumber(v) or cur
			if minVal then num = math.max(minVal, num) end
			if maxVal then num = math.min(maxVal, num) end
			cur = num
			SharedContext.Values[stateKey] = cur
			box.Text = tostring(cur)
			if githubPath then
				invokeRemoteFeature(githubPath, {
					value = cur,
					id = stateKey,
				})
			end
		end

		box.FocusLost:Connect(function()
			setValue(box.Text)
		end)
		minusBtn.MouseButton1Click:Connect(function()
			setValue(cur - step)
		end)
		plusBtn.MouseButton1Click:Connect(function()
			setValue(cur + step)
		end)

		return {
			GetValue = function() return cur end,
			SetValue = setValue,
		}
	end

	-- Две кнопки рядом: каждая при клике тянет свой файл с GitHub
	function api:AddButtonPair(leftText, leftGithubPath, rightText, rightGithubPath, payloadData)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 32)
		row.BackgroundTransparency = 1
		row.LayoutOrder = nextOrder()
		row.Parent = page

		local b1 = Instance.new("TextButton")
		b1.Size = UDim2.new(0.5, -5, 1, 0)
		b1.BackgroundColor3 = THEME.Button
		b1.Text = leftText
		b1.TextColor3 = THEME.Text
		b1.TextTruncate = Enum.TextTruncate.AtEnd
		b1.Font = Enum.Font.Code
		b1.TextSize = 12
		b1.Parent = row
		stroke(b1)
		corner(b1, 3)

		local b2 = Instance.new("TextButton")
		b2.Size = UDim2.new(0.5, -5, 1, 0)
		b2.Position = UDim2.new(0.5, 5, 0, 0)
		b2.BackgroundColor3 = THEME.Button
		b2.Text = rightText
		b2.TextColor3 = THEME.Text
		b2.TextTruncate = Enum.TextTruncate.AtEnd
		b2.Font = Enum.Font.Code
		b2.TextSize = 12
		b2.Parent = row
		stroke(b2)
		corner(b2, 3)

		b1.MouseButton1Click:Connect(function()
			if leftGithubPath then
				invokeRemoteFeature(leftGithubPath, payloadData or { action = leftText })
			end
		end)
		b2.MouseButton1Click:Connect(function()
			if rightGithubPath then
				invokeRemoteFeature(rightGithubPath, payloadData or { action = rightText })
			end
		end)
	end

	-- Ползунок со значением: тянет githubPath при изменении значения
	function api:AddValueSlider(labelPrefix, minVal, maxVal, defaultVal, decimals, githubPath, id)
		local minN = minVal or 0
		local maxN = maxVal or 100
		local cur = math.clamp(defaultVal or minN, minN, maxN)
		local dec = decimals or 0
		local mult = 10 ^ dec
		local stateKey = id or labelPrefix
		SharedContext.Values[stateKey] = cur

		local function fmt(v)
			local numStr = (dec <= 0)
				and tostring(math.floor(v + 0.5))
				or string.format("%." .. tostring(dec) .. "f", v)
			return (labelPrefix and labelPrefix ~= "") and (labelPrefix .. ": " .. numStr) or numStr
		end

		local track = Instance.new("TextButton")
		track.Size = UDim2.new(1, 0, 0, 28)
		track.BackgroundColor3 = THEME.Input
		track.BorderSizePixel = 0
		track.Text = ""
		track.LayoutOrder = nextOrder()
		track.Parent = page
		stroke(track)
		corner(track, 3)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale((cur - minN) / math.max(maxN - minN, 1), 1)
		fill.BackgroundColor3 = THEME.Active
		fill.BorderSizePixel = 0
		fill.Parent = track
		corner(fill, 3)
		registerAccent(fill, "BackgroundColor3")

		local valLabel = Instance.new("TextLabel")
		valLabel.Size = UDim2.fromScale(1, 1)
		valLabel.BackgroundTransparency = 1
		valLabel.Text = fmt(cur)
		valLabel.TextColor3 = THEME.Text
		valLabel.Font = Enum.Font.Code
		valLabel.TextSize = 13
		valLabel.ZIndex = 3
		valLabel.Parent = track

		local function updateFromX(xPos)
			local rel = math.clamp((xPos - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local raw = minN + (maxN - minN) * rel
			cur = math.floor(raw * mult + 0.5) / mult
			SharedContext.Values[stateKey] = cur
			fill.Size = UDim2.fromScale((cur - minN) / math.max(maxN - minN, 1), 1)
			valLabel.Text = fmt(cur)
			if githubPath then
				invokeRemoteFeature(githubPath, {
					value = cur,
					id = stateKey,
				})
			end
		end

		track.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				activeSliderFn = updateFromX
				updateFromX(input.Position.X)
			end
		end)

		return {
			GetValue = function() return cur end,
		}
	end

	-- Широкая кнопка: при клике тянет githubPath с GitHub
	function api:AddWideButton(text, githubPath, payloadData)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 32)
		btn.BackgroundColor3 = THEME.Button
		btn.Text = text
		btn.TextColor3 = THEME.Text
		btn.Font = Enum.Font.Code
		btn.TextSize = 13
		btn.LayoutOrder = nextOrder()
		btn.Parent = page
		stroke(btn)
		corner(btn, 3)

		btn.MouseButton1Click:Connect(function()
			if githubPath then
				invokeRemoteFeature(githubPath, payloadData or { action = text })
			end
		end)
	end

	tabsByName[key] = api
	return api
end

-- ==========================================
-- 3. ВКЛАДКИ МЕНЮ (ПУСТЫЕ ЗАГЛУШКИ ПОД GITHUB)
-- ==========================================
local espTab = addTab("esp")
local combatTab = addTab("combat")
local miscTab = addTab("misc")
local momentTab = addTab("moment")
local bindsTab = addTab("binds")
local settingsTab = addTab("settings")

-- ESP
espTab:AddCheckboxGrid({
	{
		{ label = "Highlight", default = false, githubPath = "functions/esp/highlight.lua", id = "esp_highlight" },
		{ label = "Names", default = false, githubPath = "functions/esp/names.lua", id = "esp_names" },
	},
})
espTab:AddValueSlider("Fill Alpha", 0, 100, 65, 0, "functions/esp/fill_alpha.lua", "esp_fill_alpha")

-- COMBAT
combatTab:AddCheckboxGrid({
	{
		{ label = "Aim Assist", default = false, githubPath = "functions/combat/aim_assist.lua", id = "aim_enabled" },
		{ label = "Wall Check", default = true, githubPath = "functions/combat/aim_assist.lua", id = "aim_wall_check" },
	},
})
combatTab:AddButtonPair(
	"Target: Head",
	"functions/combat/aim_assist.lua",
	"Target: Body",
	"functions/combat/aim_assist.lua",
	{ target = "Head" }
)
combatTab:AddValueSlider("FOV", 1, 360, 120, 0, "functions/combat/aim_assist.lua", "aim_fov")
combatTab:AddValueSlider("Speed", 1, 50, 12, 0, "functions/combat/aim_assist.lua", "aim_speed")

-- MISC
miscTab:AddNumberStepInput("Value (- / +)", 50, -10000, 10000, 5, "functions/misc/step_value.lua", "misc_step_value")
miscTab:AddButtonPair(
	"TP Up",
	"functions/misc/tp_up.lua",
	"Reset",
	"functions/misc/reset.lua"
)

-- MOMENT
momentTab:AddCheckboxGrid({
	{
		{ label = "Speed Hack", default = false, githubPath = "functions/moment/speed.lua", id = "speed_enabled" },
		{ label = "Infinite Jump", default = false, githubPath = "functions/moment/inf_jump.lua", id = "inf_jump_enabled" },
	},
})
momentTab:AddValueSlider("WalkSpeed", 16, 120, 16, 0, "functions/moment/speed.lua", "walk_speed")
momentTab:AddWideButton("Apply Speed", "functions/moment/speed.lua", { apply = true })

-- BINDS
bindsTab:AddButtonPair(
	"Bind: RightShift",
	"functions/binds/toggle_key.lua",
	"Bind: Insert",
	"functions/binds/toggle_key.lua",
	{ key = Enum.KeyCode.Insert }
)
bindsTab:AddButtonPair(
	"Bind: F4",
	"functions/binds/toggle_key.lua",
	"Bind: RightAlt",
	"functions/binds/toggle_key.lua",
	{ key = Enum.KeyCode.RightAlt }
)

-- SETTINGS
settingsTab:AddButtonPair(
	"Accent: Slate",
	"functions/settings/accent.lua",
	"Accent: Rose",
	"functions/settings/accent.lua",
	{ color = Color3.fromRGB(210, 60, 115) }
)
settingsTab:AddWideButton("Hide Menu", "functions/settings/hide_menu.lua")

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == CONFIG.ToggleKey then
		mainFrame.Visible = not mainFrame.Visible
	end
end)

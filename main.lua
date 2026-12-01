local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("MezaMenu2Gui")
if oldGui then
	oldGui:Destroy()
end

-- ==========================================
-- НАСТРОЙКИ ОФОРМЛЕНИЯ МЕНЮ
-- ==========================================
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
	ToggleKey = Enum.KeyCode.RightShift,
}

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

-- ==========================================
-- ОКНО, ВКЛАДКИ И КОНТЕЙНЕРЫ
-- ==========================================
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
titleLabel.Text = "Meza Menu (2.0)"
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

-- ==========================================
-- КОНСТРУКТОР ВКЛАДОК И ЭЛЕМЕНТОВ
-- ==========================================
local pages = {}
local tabsByName = {}
local activeTabBtn, activeTabUnderline, activePage
local accentTargets = {}

local function registerAccent(inst, prop)
	table.insert(accentTargets, { inst = inst, prop = prop or "BackgroundColor3" })
end

local function addTab(name)
	local key = tostring(name)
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
						box.BackgroundColor3 = state and THEME.Active or THEME.Input
						box.Text = state and "✓" or ""
						lbl.TextColor3 = state and THEME.Text or THEME.Muted
						if item.callback then
							item.callback(state)
						end
					end)
				end
			end
		end
	end

	function api:AddNumberStepInput(labelText, defaultVal, minVal, maxVal, stepVal, onChanged)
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
			box.Text = tostring(cur)
			if onChanged then
				onChanged(cur)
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

	function api:AddButtonPair(leftText, leftCb, rightText, rightCb)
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

		b1.MouseButton1Click:Connect(function() if leftCb then leftCb() end end)
		b2.MouseButton1Click:Connect(function() if rightCb then rightCb() end end)
	end

	function api:AddValueSlider(labelPrefix, minVal, maxVal, defaultVal, decimals, onChanged)
		local minN = minVal or 0
		local maxN = maxVal or 100
		local cur = math.clamp(defaultVal or minN, minN, maxN)
		local dec = decimals or 0
		local mult = 10 ^ dec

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
			fill.Size = UDim2.fromScale((cur - minN) / math.max(maxN - minN, 1), 1)
			valLabel.Text = fmt(cur)
			if onChanged then
				onChanged(cur)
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

	function api:AddWideButton(text, callback)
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
			if callback then callback() end
		end)
	end

	tabsByName[key] = api
	return api
end

-- Базовые 6 вкладок (пустые, готовы к наполнению функциями)
for _, tabName in ipairs({ "esp", "combat", "misc", "moment", "binds", "settings" }) do
	addTab(tabName)
end

-- Базовое поведение самого окна (закрытие крестиком и горячая клавиша)
local function setVisible(state)
	mainFrame.Visible = state == true
end

local function toggleVisible()
	setVisible(not mainFrame.Visible)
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

closeBtn.MouseButton1Click:Connect(function()
	setVisible(false)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == THEME.ToggleKey then
		toggleVisible()
	end
end)

-- Публичный API меню для подключения функций извне
local MenuAPI = {
	Theme = THEME,
	ScreenGui = screenGui,
	MainFrame = mainFrame,
	Tabs = tabsByName,
	AddTab = function(_, name)
		return addTab(name)
	end,
	GetTab = function(_, name)
		return tabsByName[tostring(name)] or addTab(name)
	end,
	SetVisible = function(_, state)
		setVisible(state)
	end,
	ToggleVisible = function()
		toggleVisible()
	end,
	SetToggleKey = function(_, keyCode)
		if typeof(keyCode) == "EnumItem" and keyCode.EnumType == Enum.KeyCode then
			THEME.ToggleKey = keyCode
		end
	end,
	SetAccentColor = function(_, color3)
		setAccentColor(color3)
	end,
}

_G.MezaMenuAPI = MenuAPI
return MenuAPI
-- ==========================================
-- АВТОПОДГРУЗКА extra_features.lua С GITHUB
-- ==========================================
local EXTRA_FEATURES_URL = "https://raw.githubusercontent.com/MEzaxcc/MenuMeza2.0.lua/refs/heads/main/extra_features.lua"

task.spawn(function()
	local okHttp, source = pcall(function()
		return game:HttpGet(EXTRA_FEATURES_URL)
	end)

	if not okHttp or type(source) ~= "string" or #source == 0 then
		warn("[MezaMenu] Не удалось загрузить extra_features.lua:", tostring(source))
		return
	end

	local chunk, compileErr = loadstring(source)
	if not chunk then
		warn("[MezaMenu] Ошибка компиляции extra_features.lua:", tostring(compileErr))
		return
	end

	local okRun, runErr = pcall(chunk, MenuAPI)
	if not okRun then
		warn("[MezaMenu] Ошибка выполнения extra_features.lua:", tostring(runErr))
	end
end)

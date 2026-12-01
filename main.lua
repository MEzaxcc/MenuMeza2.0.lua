local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local oldGui = playerGui:FindFirstChild("MezaPrototypeGui")
if oldGui then
	oldGui:Destroy()
end

local oldFovGui = playerGui:FindFirstChild("MezaPrototypeFovGui")
if oldFovGui then
	oldFovGui:Destroy()
end

-- ==========================================
-- 1. ТЕМЫ, НАСТРОЙКИ И СОСТОЯНИЕ ПРОТОТИПА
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

local State = {
	-- ESP
	EspHighlight = false,
	EspNames = false,
	EspFillAlpha = 0.65,
	EspColor = Color3.fromRGB(112, 106, 132),
	-- Combat Aim Assist
	AimEnabled = false,
	AimWallCheck = true,
	AimShowFov = true,
	AimTarget = "Head", -- "Head" или "Body" (или имя части тела)
	AimFov = 120,
	AimSpeed = 12,
	-- Misc
	StepValue = 50,
	TpStuds = 35,
	-- Moment
	SpeedEnabled = false,
	JumpEnabled = false,
	InfJump = false,
	WalkSpeed = 16,
	JumpPower = 50,
}

local function getHumanoid()
	local char = localPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local char = localPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function parseColorInput(raw)
	local clean = string.lower(tostring(raw or ""))
	clean = string.gsub(clean, "%s+", "")

	if clean == "slate" then
		return Color3.fromRGB(112, 106, 132)
	elseif clean == "rose" then
		return Color3.fromRGB(210, 60, 115)
	elseif clean == "emerald" or clean == "green" then
		return Color3.fromRGB(65, 175, 120)
	elseif clean == "cyan" or clean == "blue" then
		return Color3.fromRGB(70, 145, 215)
	elseif clean == "amber" or clean == "yellow" then
		return Color3.fromRGB(215, 160, 55)
	end

	local r, g, b = string.match(clean, "^(%d+),(%d+),(%d+)$")
	if r and g and b then
		return Color3.fromRGB(
			math.clamp(tonumber(r) or 112, 0, 255),
			math.clamp(tonumber(g) or 106, 0, 255),
			math.clamp(tonumber(b) or 132, 0, 255)
		)
	end

	return nil
end

local function normalizeTargetName(raw)
	local clean = string.lower(tostring(raw or ""))
	clean = string.gsub(clean, "%s+", "")
	if clean == "head" or clean == "голова" or clean == "h" then
		return "Head"
	elseif clean == "body" or clean == "тело" or clean == "torso" or clean == "hrp" or clean == "b" then
		return "Body"
	elseif raw and tostring(raw) ~= "" then
		return tostring(raw)
	end
	return "Head"
end

-- ==========================================
-- 2. ЛОГИКА ESP, COMBAT И MOMENT
-- ==========================================
local function clearPlayerEsp(plr)
	if not plr.Character then return end
	local hl = plr.Character:FindFirstChild("MezaProtoHighlight")
	if hl then hl:Destroy() end
	local head = plr.Character:FindFirstChild("Head")
	if head then
		local tag = head:FindFirstChild("MezaProtoNameTag")
		if tag then tag:Destroy() end
	end
end

local function syncEsp()
	for _, plr in ipairs(Players:GetPlayers()) do
		clearPlayerEsp(plr)
		if plr ~= localPlayer and plr.Character then
			if State.EspHighlight then
				local hl = Instance.new("Highlight")
				hl.Name = "MezaProtoHighlight"
				hl.FillColor = State.EspColor
				hl.OutlineColor = THEME.Text
				hl.FillTransparency = State.EspFillAlpha
				hl.OutlineTransparency = 0.2
				hl.Parent = plr.Character
			end

			if State.EspNames then
				local head = plr.Character:FindFirstChild("Head")
				if head then
					local bg = Instance.new("BillboardGui")
					bg.Name = "MezaProtoNameTag"
					bg.Size = UDim2.fromOffset(140, 22)
					bg.StudsOffset = Vector3.new(0, 2.4, 0)
					bg.AlwaysOnTop = true
					bg.Parent = head

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundTransparency = 1
					lbl.Text = plr.DisplayName
					lbl.TextColor3 = THEME.Text
					lbl.TextStrokeTransparency = 0.4
					lbl.Font = Enum.Font.Code
					lbl.TextSize = 12
					lbl.Parent = bg
				end
			end
		end
	end
end

-- Видимый круг FOV
local fovGui = Instance.new("ScreenGui")
fovGui.Name = "MezaPrototypeFovGui"
fovGui.ResetOnSpawn = false
fovGui.IgnoreGuiInset = true
fovGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
fovGui.Parent = playerGui

local fovCircle = Instance.new("Frame")
fovCircle.Name = "FovCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.BackgroundTransparency = 1
fovCircle.BorderSizePixel = 0
fovCircle.Visible = false
fovCircle.Parent = fovGui

local fovCorner = Instance.new("UICner") -- заменим ниже на UICorner
fovCorner:Destroy()
local uic = Instance.new("UICorner")
uic.CornerRadius = UDim.new(1, 0)
uic.Parent = fovCircle

local fovStroke = Instance.new("UIStroke")
fovStroke.Thickness = 1.5
fovStroke.Transparency = 0.2
fovStroke.Color = THEME.Active
fovStroke.Parent = fovCircle

local function getAimPart(character)
	if not character then return nil end
	if State.AimTarget == "Head" then
		return character:FindFirstChild("Head")
			or character:FindFirstChild("HumanoidRootPart")
	elseif State.AimTarget == "Body" then
		return character:FindFirstChild("HumanoidRootPart")
			or character:FindFirstChild("UpperTorso")
			or character:FindFirstChild("Torso")
	else
		return character:FindFirstChild(State.AimTarget)
			or character:FindFirstChild("HumanoidRootPart")
	end
end

local function isTargetVisible(camera, targetPart, targetChar)
	if not State.AimWallCheck then
		return true
	end

	local origin = camera.CFrame.Position
	local direction = targetPart.Position - origin

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { targetChar }
	if localPlayer.Character then
		table.insert(ignore, localPlayer.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true

	local hit = Workspace:Raycast(origin, direction, params)
	return hit == nil
end

local function findBestAimTarget(camera)
	local vp = camera.ViewportSize
	local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	local bestPart = nil
	local bestDist = State.AimFov

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local part = getAimPart(plr.Character)
			if hum and hum.Health > 0 and part then
				local screenPt, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen and screenPt.Z > 0 then
					local d = (Vector2.new(screenPt.X, screenPt.Y) - center).Magnitude
					if d <= bestDist and isTargetVisible(camera, part, plr.Character) then
						bestDist = d
						bestPart = part
					end
				end
			end
		end
	end

	return bestPart
end

local function applyMovement()
	local hum = getHumanoid()
	if not hum then return end
	hum.WalkSpeed = State.SpeedEnabled and State.WalkSpeed or 16
	hum.UseJumpPower = true
	hum.JumpPower = State.JumpEnabled and State.JumpPower or 50
end

-- ==========================================
-- 3. ПОСТРОЕНИЕ ОКНА И ВИДЖЕТОВ МЕНЮ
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
screenGui.Name = "MezaPrototypeGui"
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
titleLabel.Text = "Meza Menu (2.0) - Prototype"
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
local activeTabBtn, activeTabUnderline, activePage
local accentTargets = {}

local function registerAccent(inst, prop)
	table.insert(accentTargets, { inst = inst, prop = prop or "BackgroundColor3" })
end

local function setAccent(col)
	if typeof(col) ~= "Color3" then return end
	THEME.Active = col
	panel.ScrollBarImageColor3 = col
	fovStroke.Color = col
	for _, entry in ipairs(accentTargets) do
		if entry.inst and entry.inst.Parent then
			entry.inst[entry.prop] = col
		end
	end
end

local function addTab(name)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(0, 28)
	btn.AutomaticSize = Enum.AutomaticSize.X
	btn.BackgroundTransparency = 1
	btn.Text = name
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

	local tabApi = {}

	function tabApi:AddLabel(text)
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

	function tabApi:AddTextInput(labelText, defaultText, placeholderText, onSubmit)
		local wrap = Instance.new("Frame")
		wrap.Size = UDim2.new(1, 0, 0, 56)
		wrap.BackgroundTransparency = 1
		wrap.LayoutOrder = nextOrder()
		wrap.Parent = page

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 18)
		lbl.BackgroundTransparency = 1
		lbl.Text = labelText
		lbl.TextColor3 = THEME.Muted
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.Code
		lbl.TextSize = 12
		lbl.Parent = wrap

		local box = Instance.new("TextBox")
		box.Size = UDim2.new(1, 0, 0, 30)
		box.Position = UDim2.fromOffset(0, 22)
		box.BackgroundColor3 = THEME.Input
		box.Text = tostring(defaultText or "")
		box.PlaceholderText = tostring(placeholderText or "")
		box.TextColor3 = THEME.Text
		box.PlaceholderColor3 = THEME.Muted
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.ClearTextOnFocus = false
		box.Font = Enum.Font.Code
		box.TextSize = 13
		box.Parent = wrap
		stroke(box)
		corner(box, 3)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.Parent = box

		box.FocusLost:Connect(function()
			if onSubmit then
				onSubmit(box.Text)
			end
		end)

		return {
			SetText = function(t) box.Text = tostring(t) end,
			GetText = function() return box.Text end,
		}
	end

	function tabApi:AddCheckboxGrid(rowsData)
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

	function tabApi:AddNumberStepInput(labelText, defaultVal, minVal, maxVal, stepVal, onChanged)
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

	function tabApi:AddButtonPair(leftText, leftCb, rightText, rightCb)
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

	function tabApi:AddValueSlider(labelPrefix, minVal, maxVal, defaultVal, decimals, onChanged)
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

	function tabApi:AddWideButton(text, callback)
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

	return tabApi
end

-- ==========================================
-- 4. НАПОЛНЕНИЕ ВКЛАДОК ПРОТОТИПА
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
		{ label = "Highlight", default = false, callback = function(v)
			State.EspHighlight = v
			syncEsp()
		end },
		{ label = "Names", default = false, callback = function(v)
			State.EspNames = v
			syncEsp()
		end },
	},
})
espTab:AddValueSlider("Fill Alpha", 0, 100, 65, 0, function(v)
	State.EspFillAlpha = v / 100
	syncEsp()
end)
espTab:AddTextInput("ESP Color (Slate / Rose / Cyan / R,G,B)", "Slate", "Slate / Rose / Cyan / 112,106,132", function(txt)
	local col = parseColorInput(txt)
	if col then
		State.EspColor = col
		syncEsp()
	end
end)

-- COMBAT (Aim Assist + видимый FOV + выбор таргета и ввод варианта)
local targetInfo = combatTab:AddLabel("Target: Head")
local targetInputRef = nil

local function setAimTarget(val, fromBox)
	local norm = normalizeTargetName(val)
	State.AimTarget = norm
	targetInfo.Text = "Target: " .. norm
	if targetInputRef and not fromBox then
		targetInputRef.SetText(norm)
	end
end

combatTab:AddCheckboxGrid({
	{
		{ label = "Aim Assist", default = false, callback = function(v)
			State.AimEnabled = v
		end },
		{ label = "Wall Check", default = true, callback = function(v)
			State.AimWallCheck = v
		end },
	},
	{
		{ label = "Show FOV", default = true, callback = function(v)
			State.AimShowFov = v
		end },
		nil,
	},
})
combatTab:AddButtonPair(
	"Target: Head",
	function() setAimTarget("Head", false) end,
	"Target: Body",
	function() setAimTarget("Body", false) end
)
targetInputRef = combatTab:AddTextInput("Target Input (Head / Body / PartName)", "Head", "Head / Body / UpperTorso", function(txt)
	setAimTarget(txt, true)
end)
combatTab:AddValueSlider("FOV", 1, 360, 120, 0, function(v)
	State.AimFov = v
end)
combatTab:AddValueSlider("Speed", 1, 50, 12, 0, function(v)
	State.AimSpeed = v
end)

-- MISC
local stepBox = miscTab:AddNumberStepInput("Step Value (- / +)", 50, -10000, 10000, 5, function(v)
	State.StepValue = v
end)
miscTab:AddTextInput("TP Studs", "35", "Например: 35", function(txt)
	local num = tonumber(txt)
	if num then
		State.TpStuds = num
	end
end)
miscTab:AddButtonPair(
	"TP Up",
	function()
		local root = getRoot()
		if root then
			root.CFrame = root.CFrame + Vector3.new(0, State.TpStuds, 0)
		end
	end,
	"Reset",
	function()
		State.SpeedEnabled = false
		State.JumpEnabled = false
		State.InfJump = false
		State.EspHighlight = false
		State.EspNames = false
		State.AimEnabled = false
		State.WalkSpeed = 16
		State.JumpPower = 50
		stepBox.SetValue(50)
		applyMovement()
		syncEsp()
	end
)

-- MOMENT
momentTab:AddCheckboxGrid({
	{
		{ label = "Speed Hack", default = false, callback = function(v)
			State.SpeedEnabled = v
			applyMovement()
		end },
		{ label = "Jump Hack", default = false, callback = function(v)
			State.JumpEnabled = v
			applyMovement()
		end },
	},
	{
		{ label = "Infinite Jump", default = false, callback = function(v)
			State.InfJump = v
		end },
		nil,
	},
})
local speedSlider = momentTab:AddValueSlider("WalkSpeed", 16, 120, 16, 0, function(v)
	State.WalkSpeed = v
	if State.SpeedEnabled then applyMovement() end
end)
local jumpSlider = momentTab:AddValueSlider("JumpPower", 50, 180, 50, 0, function(v)
	State.JumpPower = v
	if State.JumpEnabled then applyMovement() end
end)
momentTab:AddWideButton("Apply Speed & Jump", function()
	State.WalkSpeed = speedSlider.GetValue()
	State.JumpPower = jumpSlider.GetValue()
	applyMovement()
end)

-- BINDS
local bindStatus = bindsTab:AddLabel("Toggle Key: RightShift")
local function setToggleKey(kc)
	if typeof(kc) == "EnumItem" and kc.EnumType == Enum.KeyCode then
		THEME.ToggleKey = kc
		bindStatus.Text = "Toggle Key: " .. kc.Name
	end
end
bindsTab:AddButtonPair(
	"Bind: RightShift",
	function() setToggleKey(Enum.KeyCode.RightShift) end,
	"Bind: Insert",
	function() setToggleKey(Enum.KeyCode.Insert) end
)
bindsTab:AddButtonPair(
	"Bind: F4",
	function() setToggleKey(Enum.KeyCode.F4) end,
	"Bind: RightAlt",
	function() setToggleKey(Enum.KeyCode.RightAlt) end
)
bindsTab:AddTextInput("KeyCode Input (F6 / Home / End)", "RightShift", "RightShift / Insert / F6", function(txt)
	local trimmed = string.gsub(tostring(txt or ""), "%s+", "")
	local ok, kc = pcall(function()
		return Enum.KeyCode[trimmed]
	end)
	if ok and kc then
		setToggleKey(kc)
	end
end)

-- SETTINGS
settingsTab:AddButtonPair(
	"Accent: Slate",
	function() setAccent(Color3.fromRGB(112, 106, 132)) end,
	"Accent: Rose",
	function() setAccent(Color3.fromRGB(210, 60, 115)) end
)
settingsTab:AddTextInput("Custom Accent (R,G,B)", "112,106,132", "Например: 210,60,115", function(txt)
	local col = parseColorInput(txt)
	if col then
		setAccent(col)
	end
end)
settingsTab:AddWideButton("Hide Menu", function()
	mainFrame.Visible = false
end)

-- ==========================================
-- 5. СОБЫТИЯ И ЦИКЛЫ ПРОТОТИПА
-- ==========================================
localPlayer.CharacterAdded:Connect(function()
	task.wait(0.1)
	applyMovement()
end)

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function()
		if State.EspHighlight or State.EspNames then
			task.wait(0.2)
			syncEsp()
		end
	end)
end)

UserInputService.JumpRequest:Connect(function()
	if State.InfJump then
		local hum = getHumanoid()
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == THEME.ToggleKey then
		mainFrame.Visible = not mainFrame.Visible
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local camera = Workspace.CurrentCamera
	local showFov = State.AimShowFov and mainFrame.Visible
	fovCircle.Visible = showFov

	if showFov then
		local diam = math.max(2, State.AimFov * 2)
		fovCircle.Size = UDim2.fromOffset(diam, diam)
	end

	if State.SpeedEnabled then
		local hum = getHumanoid()
		if hum and hum.WalkSpeed ~= State.WalkSpeed then
			hum.WalkSpeed = State.WalkSpeed
		end
	end

	if State.AimEnabled and camera then
		local targetPart = findBestAimTarget(camera)
		if targetPart then
			local curCF = camera.CFrame
			local goalCF = CFrame.lookAt(curCF.Position, targetPart.Position)
			local alpha = math.clamp(State.AimSpeed * dt, 0, 1)
			camera.CFrame = curCF:Lerp(goalCF, alpha)
		end
	end
end)

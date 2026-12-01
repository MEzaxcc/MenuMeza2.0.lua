local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local UI = {}

function UI.new(options)
	options = options or {}
	local titleText = options.Title or "Client Menu"
	local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift
	local width = options.Width or 440
	local height = options.Height or 300

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local oldGui = playerGui:FindFirstChild("ModularClientMenu")
	if oldGui then
		oldGui:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ModularClientMenu"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.Size = UDim2.fromOffset(width, height)
	mainFrame.Position = UDim2.fromScale(0.5, 0.5)
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = screenGui

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -20, 0, 36)
	titleLabel.Position = UDim2.fromOffset(10, 8)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = titleText
	titleLabel.TextColor3 = Color3.fromRGB(240, 240, 245)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 16
	titleLabel.Parent = mainFrame

	local container = Instance.new("ScrollingFrame")
	container.Name = "ItemsContainer"
	container.Size = UDim2.new(1, -20, 1, -54)
	container.Position = UDim2.fromOffset(10, 48)
	container.BackgroundTransparency = 1
	container.ScrollBarThickness = 4
	container.CanvasSize = UDim2.new(0, 0, 0, 0)
	container.AutomaticCanvasSize = Enum.AutomaticSize.Y
	container.Parent = mainFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	local menu = {}

	function menu:SetVisible(state)
		mainFrame.Visible = state
	end

	function menu:ToggleVisible()
		mainFrame.Visible = not mainFrame.Visible
	end

	function menu:AddToggle(text, defaultState, callback)
		local state = defaultState == true

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 36)
		btn.BackgroundColor3 = Color3.fromRGB(36, 36, 42)
		btn.TextColor3 = Color3.fromRGB(235, 235, 240)
		btn.Font = Enum.Font.Gotham
		btn.TextSize = 14
		btn.BorderSizePixel = 0
		btn.Parent = container

		local function refresh()
			btn.Text = string.format("%s: %s", text, state and "ON" or "OFF")
			btn.BackgroundColor3 = state and Color3.fromRGB(45, 110, 75) or Color3.fromRGB(36, 36, 42)
		end

		refresh()

		btn.MouseButton1Click:Connect(function()
			state = not state
			refresh()
			if callback then
				callback(state)
			end
		end)

		if state and callback then
			callback(true)
		end

		return btn
	end

	function menu:AddButton(text, callback)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 36)
		btn.BackgroundColor3 = Color3.fromRGB(42, 42, 52)
		btn.TextColor3 = Color3.fromRGB(235, 235, 240)
		btn.Font = Enum.Font.Gotham
		btn.TextSize = 14
		btn.BorderSizePixel = 0
		btn.Text = text
		btn.Parent = container

		btn.MouseButton1Click:Connect(function()
			if callback then
				callback()
			end
		end)

		return btn
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == toggleKey then
			menu:ToggleVisible()
		end
	end)

	return menu
end

return UI

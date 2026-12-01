local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MenuAPI = ...
if type(MenuAPI) ~= "table" then
	MenuAPI = _G.MezaMenuAPI
end
if not MenuAPI then return end

local player = Players.LocalPlayer

-- Локальное состояние только для новых функций
local ExtraState = {
	NoClip = false,
	HighJump = false,
	ExtraJumpPower = 85,
}

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- NoClip (проход сквозь стены на клиенте)
RunService.Stepped:Connect(function()
	if not ExtraState.NoClip then return end
	local char = player.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") and part.CanCollide then
			part.CanCollide = false
		end
	end
end)

-- Применение повышенного прыжка при респавне
player.CharacterAdded:Connect(function()
	task.wait(0.15)
	local hum = getHumanoid()
	if hum and ExtraState.HighJump then
		hum.UseJumpPower = true
		hum.JumpPower = ExtraState.ExtraJumpPower
	end
end)

-- Добавляем элементы в существующие вкладки меню
local momentTab = MenuAPI:GetTab("moment")
local miscTab = MenuAPI:GetTab("misc")

momentTab:AddCheckboxGrid({
	{
		{
			label = "NoClip",
			default = false,
			callback = function(v)
				ExtraState.NoClip = v
			end,
		},
		{
			label = "High Jump",
			default = false,
			callback = function(v)
				ExtraState.HighJump = v
				local hum = getHumanoid()
				if hum then
					hum.UseJumpPower = true
					hum.JumpPower = v and ExtraState.ExtraJumpPower or 50
				end
			end,
		},
	},
})

momentTab:AddValueSlider("Extra JumpPower", 50, 220, 85, 0, function(val)
	ExtraState.ExtraJumpPower = val
	local hum = getHumanoid()
	if hum and ExtraState.HighJump then
		hum.UseJumpPower = true
		hum.JumpPower = val
	end
end)

miscTab:AddWideButton("TP Forward +20", function()
	local root = getRoot()
	if root then
		root.CFrame = root.CFrame + (root.CFrame.LookVector * 20)
	end
end)

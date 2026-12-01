local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Ждём MenuAPI, если main.lua запустился параллельно или чуть позже
local MenuAPI = ...
if type(MenuAPI) ~= "table" then
	local waited = 0
	while not _G.MezaMenuAPI and waited < 10 do
		waited += task.wait(0.05)
	end
	MenuAPI = _G.MezaMenuAPI
end

if not MenuAPI then
	warn("[extra_features] MenuAPI не найден: убедитесь, что main.lua уже запущен")
	return
end

local localPlayer = Players.LocalPlayer

-- ==========================================
-- ЧАСТЬ 1: COMBAT — AIM ASSIST
-- ==========================================
local AimState = {
	Enabled = false,
	TargetPart = "Head", -- "Head" или "Body"
	WallCheck = true,
	Fov = 120,          -- 1..360
	Speed = 12,         -- скорость притягивания
}

local function getAimPart(character)
	if not character then return nil end
	if AimState.TargetPart == "Head" then
		return character:FindFirstChild("Head")
			or character:FindFirstChild("HumanoidRootPart")
	end
	return character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
end

local function isVisible(camera, targetPart, targetCharacter)
	if not AimState.WallCheck then
		return true
	end

	local origin = camera.CFrame.Position
	local direction = targetPart.Position - origin

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { targetCharacter }
	if localPlayer.Character then
		table.insert(ignore, localPlayer.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true

	local hit = Workspace:Raycast(origin, direction, params)
	return hit == nil
end

local function findBestAimTarget(camera)
	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)

	local bestPart = nil
	local bestDist = AimState.Fov

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local part = getAimPart(plr.Character)

			if hum and hum.Health > 0 and part then
				local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen and screenPos.Z > 0 then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
					if dist <= bestDist and isVisible(camera, part, plr.Character) then
						bestDist = dist
						bestPart = part
					end
				end
			end
		end
	end

	return bestPart
end

RunService.RenderStepped:Connect(function(dt)
	if not AimState.Enabled then return end
	local camera = Workspace.CurrentCamera
	if not camera then return end

	local targetPart = findBestAimTarget(camera)
	if not targetPart then return end

	local currentCF = camera.CFrame
	local targetCF = CFrame.lookAt(currentCF.Position, targetPart.Position)
	local alpha = math.clamp(AimState.Speed * dt, 0, 1)

	camera.CFrame = currentCF:Lerp(targetCF, alpha)
end)

local combatTab = MenuAPI:GetTab("combat")
local targetStatus = combatTab:AddLabel("Aim Target: Head")

combatTab:AddCheckboxGrid({
	{
		{
			label = "Aim Assist",
			default = false,
			callback = function(state)
				AimState.Enabled = state
			end,
		},
		{
			label = "Wall Check",
			default = true,
			callback = function(state)
				AimState.WallCheck = state
			end,
		},
	},
})

combatTab:AddButtonPair(
	"Target: Head",
	function()
		AimState.TargetPart = "Head"
		targetStatus.Text = "Aim Target: Head"
	end,
	"Target: Body",
	function()
		AimState.TargetPart = "Body"
		targetStatus.Text = "Aim Target: Body"
	end
)

combatTab:AddValueSlider("FOV", 1, 360, 120, 0, function(val)
	AimState.Fov = val
end)

combatTab:AddValueSlider("Speed", 1, 50, 12, 0, function(val)
	AimState.Speed = val
end)

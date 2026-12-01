local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MenuAPI = ...
if type(MenuAPI) ~= "table" then
	MenuAPI = _G.MezaMenuAPI
end
if not MenuAPI then
	warn("[Combat AimAssist] MenuAPI не найден. Сначала запустите main.lua")
	return
end

local localPlayer = Players.LocalPlayer

local AimState = {
	Enabled = false,
	TargetPart = "Head", -- "Head" или "Body"
	WallCheck = true,
	Fov = 120,          -- от 1 до 360
	Smoothness = 12,    -- скорость притягивания (чем выше, тем быстрее)
}

local function getTargetPart(character)
	if not character then return nil end
	if AimState.TargetPart == "Head" then
		return character:FindFirstChild("Head")
			or character:FindFirstChild("HumanoidRootPart")
	else
		return character:FindFirstChild("HumanoidRootPart")
			or character:FindFirstChild("UpperTorso")
			or character:FindFirstChild("Torso")
	end
end

local function hasLineOfSight(camera, targetPart, targetCharacter)
	if not AimState.WallCheck then
		return true
	end

	local origin = camera.CFrame.Position
	local direction = targetPart.Position - origin

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreList = { targetCharacter }
	if localPlayer.Character then
		table.insert(ignoreList, localPlayer.Character)
	end
	params.FilterDescendantsInstances = ignoreList
	params.IgnoreWater = true

	local result = Workspace:Raycast(origin, direction, params)
	-- Если луч ни во что не упёрся — путь свободен (цель видна)
	return result == nil
end

local function findBestTarget(camera)
	local viewport = camera.ViewportSize
	local screenCenter = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)

	local bestPart = nil
	local bestScreenDist = AimState.Fov

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local part = getTargetPart(plr.Character)

			if hum and hum.Health > 0 and part then
				local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen and screenPos.Z > 0 then
					local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
					if dist2D <= bestScreenDist then
						if hasLineOfSight(camera, part, plr.Character) then
							bestScreenDist = dist2D
							bestPart = part
						end
					end
				end
			end
		end
	end

	return bestPart
end

-- Цикл плавного притягивания камеры
RunService.RenderStepped:Connect(function(dt)
	if not AimState.Enabled then return end

	local camera = Workspace.CurrentCamera
	if not camera then return end

	local targetPart = findBestTarget(camera)
	if not targetPart then return end

	local currentCF = camera.CFrame
	local desiredCF = CFrame.lookAt(currentCF.Position, targetPart.Position)
	local alpha = math.clamp(AimState.Smoothness * dt, 0, 1)

	camera.CFrame = currentCF:Lerp(desiredCF, alpha)
end)

-- ==========================================
-- ИНТЕРФЕЙС ВО ВКЛАДКЕ "combat"
-- ==========================================
local combatTab = MenuAPI:GetTab("combat")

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
	end,
	"Target: Body",
	function()
		AimState.TargetPart = "Body"
	end
)

combatTab:AddValueSlider("FOV", 1, 360, 120, 0, function(val)
	AimState.Fov = val
end)

combatTab:AddValueSlider("Speed", 1, 50, 12, 0, function(val)
	AimState.Smoothness = val
end)

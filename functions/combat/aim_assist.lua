local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local initialized = false
local fovGui = nil
local fovCircle = nil
local targetInputBox = nil
local statusLabel = nil

local AimConfig = {
	TargetPart = "Head", -- "Head" или "Body" (или имя части тела вроде "HumanoidRootPart", "UpperTorso")
}

local function normalizeTargetInput(raw)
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

local function setTargetPart(newTarget, fromBox)
	local resolved = normalizeTargetInput(newTarget)
	AimConfig.TargetPart = resolved

	if statusLabel and statusLabel.Parent then
		statusLabel.Text = "Target: " .. resolved
	end
	if targetInputBox and targetInputBox.Parent and not fromBox then
		targetInputBox.Text = resolved
	end
end

local function ensureFovCircle()
	if fovCircle and fovCircle.Parent then
		return
	end

	local old = playerGui:FindFirstChild("MezaAimFovGui")
	if old then
		old:Destroy()
	end

	fovGui = Instance.new("ScreenGui")
	fovGui.Name = "MezaAimFovGui"
	fovGui.ResetOnSpawn = false
	fovGui.IgnoreGuiInset = true
	fovGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	fovGui.Parent = playerGui

	fovCircle = Instance.new("Frame")
	fovCircle.Name = "FovCircle"
	fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
	fovCircle.Position = UDim2.fromScale(0.5, 0.5)
	fovCircle.BackgroundTransparency = 1
	fovCircle.BorderSizePixel = 0
	fovCircle.Visible = false
	fovCircle.Parent = fovGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = fovCircle

	local stroke = Instance.new("UIStroke")
	stroke.Name = "CircleStroke"
	stroke.Thickness = 1.5
	stroke.Transparency = 0.25
	stroke.Color = Color3.fromRGB(225, 222, 235)
	stroke.Parent = fovCircle
end

local function updateFovCircle(enabled, fovRadius, accentColor)
	ensureFovCircle()
	if not fovCircle or not fovCircle.Parent then
		return
	end

	fovCircle.Visible = enabled == true
	local diameter = math.max(2, (tonumber(fovRadius) or 120) * 2)
	fovCircle.Size = UDim2.fromOffset(diameter, diameter)

	local stroke = fovCircle:FindFirstChild("CircleStroke")
	if stroke and typeof(accentColor) == "Color3" then
		stroke.Color = accentColor
	end
end

local function getAimPart(character)
	if not character then return nil end

	if AimConfig.TargetPart == "Head" then
		return character:FindFirstChild("Head")
			or character:FindFirstChild("HumanoidRootPart")
	elseif AimConfig.TargetPart == "Body" then
		return character:FindFirstChild("HumanoidRootPart")
			or character:FindFirstChild("UpperTorso")
			or character:FindFirstChild("Torso")
	else
		return character:FindFirstChild(AimConfig.TargetPart)
			or character:FindFirstChild("HumanoidRootPart")
	end
end

local function isVisible(camera, targetPart, targetCharacter, wallCheck)
	if not wallCheck then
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

local function findBestTarget(camera, fov, wallCheck)
	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)

	local bestPart = nil
	local bestDist = fov

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local part = getAimPart(plr.Character)

			if hum and hum.Health > 0 and part then
				local screenPos, onScreen = camera:WorldToViewportPoint(part.Position)
				if onScreen and screenPos.Z > 0 then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
					if dist <= bestDist and isVisible(camera, part, plr.Character, wallCheck) then
						bestDist = dist
						bestPart = part
					end
				end
			end
		end
	end

	return bestPart
end

local function mountTargetField(ctx)
	if targetInputBox and targetInputBox.Parent then
		return
	end

	local combatTab = ctx and ctx.CombatTab
	if not combatTab then
		return
	end

	-- Ищем контейнер страницы по уже существующему элементу на вкладке combat
	local page = nil
	for _, desc in ipairs(playerGui:GetDescendants()) do
		if desc:IsA("TextButton") and desc.Text == "Target: Head" then
			page = desc.Parent and desc.Parent.Parent
			break
		end
	end

	if not page then
		return
	end

	local theme = (ctx and ctx.Theme) or {}
	local wrap = Instance.new("Frame")
	wrap.Name = "AimTargetInputWrap"
	wrap.Size = UDim2.new(1, 0, 0, 54)
	wrap.BackgroundTransparency = 1
	wrap.LayoutOrder = 99
	wrap.Parent = page

	statusLabel = Instance.new("TextLabel")
	statusLabel.Size = UDim2.new(1, 0, 0, 18)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = "Target: " .. AimConfig.TargetPart .. " (Head / Body / Part)"
	statusLabel.TextColor3 = theme.Muted or Color3.fromRGB(130, 125, 148)
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.Font = Enum.Font.Code
	statusLabel.TextSize = 12
	statusLabel.Parent = wrap

	targetInputBox = Instance.new("TextBox")
	targetInputBox.Size = UDim2.new(1, 0, 0, 30)
	targetInputBox.Position = UDim2.fromOffset(0, 22)
	targetInputBox.BackgroundColor3 = theme.Input or Color3.fromRGB(36, 32, 46)
	targetInputBox.Text = AimConfig.TargetPart
	targetInputBox.PlaceholderText = "Head / Body / UpperTorso..."
	targetInputBox.TextColor3 = theme.Text or Color3.fromRGB(225, 222, 235)
	targetInputBox.TextXAlignment = Enum.TextXAlignment.Left
	targetInputBox.ClearTextOnFocus = false
	targetInputBox.Font = Enum.Font.Code
	targetInputBox.TextSize = 13
	targetInputBox.Parent = wrap

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = targetInputBox

	local stroke = Instance.new("UIStroke")
	stroke.Color = theme.Border or Color3.fromRGB(54, 49, 68)
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = targetInputBox

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 3)
	corner.Parent = targetInputBox

	targetInputBox.FocusLost:Connect(function()
		setTargetPart(targetInputBox.Text, true)
	end)
end

local function ensureLoop(ctx)
	if initialized then return end
	initialized = true
	ensureFovCircle()

	RunService.RenderStepped:Connect(function(dt)
		local vals = ctx and ctx.Values
		local enabled = vals and vals["aim_enabled"] == true
		local fov = tonumber(vals and vals["aim_fov"]) or 120
		local speed = tonumber(vals and vals["aim_speed"]) or 12
		local wallCheck = not (vals and vals["aim_wall_check"] == false)
		local accent = ctx and ctx.Theme and ctx.Theme.Active

		updateFovCircle(enabled, fov, accent)

		if not enabled then
			return
		end

		local camera = Workspace.CurrentCamera
		if not camera then return end

		local targetPart = findBestTarget(camera, fov, wallCheck)
		if not targetPart then return end

		local currentCF = camera.CFrame
		local targetCF = CFrame.lookAt(currentCF.Position, targetPart.Position)
		local alpha = math.clamp(speed * dt, 0, 1)

		camera.CFrame = currentCF:Lerp(targetCF, alpha)
	end)
end

return function(payload, ctx)
	ensureLoop(ctx)
	mountTargetField(ctx)

	if type(payload) == "table" and payload.action then
		if string.find(payload.action, "Head", 1, true) then
			setTargetPart("Head", false)
		elseif string.find(payload.action, "Body", 1, true) then
			setTargetPart("Body", false)
		end
	end
end
